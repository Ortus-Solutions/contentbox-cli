/**
 * Set up a ContentBox site: run the database migrations, create the administrator and the default site,
 * and start the site so the first start finishes the setup.
 *
 * ContentBox 7 has no web installer. Run this once after `contentbox install`, or from a script. Leave the
 * password out and you are asked for it, the input is masked.
 *
 * .
 * {code:bash}
 * contentbox setup adminUsername=admin adminEmail=me@example.com
 * contentbox setup adminUsername=admin adminEmail=me@example.com adminPassword=... siteName="My Site"
 * {code}
 *
 **/
component {

	/**
	 * Set up ContentBox in the current working directory
	 *
	 * @adminUsername The username of the administrator
	 * @adminEmail The email of the administrator
	 * @adminPassword The password of the administrator, you are asked for it when it is left out
	 * @adminFirstName The first name of the administrator
	 * @adminLastName The last name of the administrator
	 * @siteName The name of the default site
	 * @siteTagLine The tag line of the default site
	 * @siteDomain The domain of the default site, default is 127.0.0.1
	 * @siteEmail The email notifications are sent to, defaults to the administrator email
	 * @migrate Run the database migrations first
	 * @startServer Start the CommandBox server so the setup runs now, otherwise the setup runs the next time the site starts
	 * @siteUrl The URL to wait on while the first start runs, defaults to the URL of the CommandBox server
	 * @timeout How many seconds to wait for the first start, the ORM and the database make it slow
	 * @showBanner Show the ContentBox banner
	 **/
	function run(
		adminUsername = "admin",
		required adminEmail,
		adminPassword       = "",
		adminFirstName      = "",
		adminLastName       = "",
		siteName            = "",
		siteTagLine         = "",
		siteDomain          = "",
		siteEmail           = "",
		boolean migrate     = true,
		boolean startServer = true,
		siteUrl             = "",
		numeric timeout     = 300,
		boolean showBanner  = true
	){
		var installDir = getCWD();
		var envFile    = installDir & "/.env";

		if ( arguments.showBanner ) {
			banner().render( print, "Setup" );
		}

		if ( !fileExists( envFile ) ) {
			error( "There is no .env in #installDir#. Run this from your ContentBox site, created by 'contentbox install'." );
			return;
		}

		if ( !len( arguments.adminPassword ) ) {
			arguments.adminPassword = ask(
				message = "Enter the password of the administrator? ",
				mask    = "*"
			);
		}

		var values = "";
		try {
			values = setupEnv().toVariables( arguments );
		} catch ( "SetupEnvironment.InvalidOptions" e ) {
			error( "ContentBox cannot be set up: #e.message#" );
			return;
		}

		// The database first, ContentBox needs its tables to create the administrator
		if ( arguments.migrate ) {
			print.blueLine( "Please wait while we run your database migrations..." ).toConsole();
			command( "migrate install manager='contentbox'" ).run();
			command( "migrate up manager='contentbox'" ).run();
		}

		// ContentBox sets itself up on its first start from these values
		fileWrite(
			envFile,
			setupEnv().apply( fileRead( envFile, "utf-8" ), values ),
			"utf-8"
		);
		print.greenLine( "√ The setup options were written to the .env" ).toConsole();

		if ( !arguments.startServer ) {
			print
				.line()
				.yellowLine(
					"The setup runs the first time ContentBox starts, then remove the admin password (CONTENTBOX_ADMIN_PASSWORD) from the .env."
				)
				.line();
			return;
		}

		print.blueLine( "Please wait while we start your server, the first start takes a minute..." ).toConsole();
		bootServer();

		// ContentBox sets itself up while it starts, so wait until the site answers
		var url = len( arguments.siteUrl ) ? arguments.siteUrl : resolveSiteUrl();
		if ( !waitForSite( url, arguments.timeout ) ) {
			error(
				"ContentBox did not answer on #url# within #arguments.timeout# seconds. The setup options stay in the .env, check the server logs, then remove CONTENTBOX_ADMIN_PASSWORD from the .env."
			);
			return;
		}

		// The password was only needed for that first start
		fileWrite(
			envFile,
			setupEnv().removeSecrets( fileRead( envFile, "utf-8" ) ),
			"utf-8"
		);
		print.greenLine( "√ The admin password was removed from the .env" );

		print.greenLine( "√ ContentBox is set up. Log in to the administrator as '#arguments.adminUsername#'." );
		command( "server open" ).params( URI = "/cbadmin" ).run();
	}

	/**
	 * Start the server of this folder, stopping it first when it is running. `server restart` cannot be used,
	 * it fails when the folder never had a server.
	 */
	private void function bootServer(){
		try {
			command( "server stop" ).run();
		} catch ( any e ) {
			// there is no server to stop yet
		}
		command( "server start" ).run();
	}

	/**
	 * The base URL of the CommandBox server of this folder. Replaced in specs.
	 */
	private string function resolveSiteUrl(){
		return trim( command( "server info" ).params( property = "defaultBaseURL" ).run( returnOutput = true ) );
	}

	/**
	 * Ask the site for its home page until it answers 200. Replaced in specs.
	 *
	 * @url     The URL to ask
	 * @timeout The seconds to wait
	 *
	 * @return True once the site answered
	 */
	private boolean function waitForSite(
		required string url,
		required numeric timeout
	){
		var deadline = getTickCount() + ( arguments.timeout * 1000 );
		while ( getTickCount() < deadline ) {
			try {
				var connection = createObject( "java", "java.net.URI" )
					.create( arguments.url )
					.toURL()
					.openConnection();
				connection.setConnectTimeout( 10000 );
				connection.setReadTimeout( 120000 );
				if ( connection.getResponseCode() == 200 ) {
					return true;
				}
			} catch ( any e ) {
				// not up yet
			}
			sleep( 5000 );
		}
		return false;
	}

	/**
	 * The setup options model
	 */
	private function setupEnv(){
		return getInstance( "SetupEnvironment@contentbox-cli" );
	}

	/**
	 * The banner model: ContentBox ASCII logo with gradient themes.
	 */
	private function banner(){
		return getInstance( "Banner@contentbox-cli" );
	}

}
