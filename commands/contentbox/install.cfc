/**
 * A CLI based ContentBox installer. This is an automated approach to installing ContentBox.
 *
 * This command is meant to be ran and not expecting user feedback.
 * ContentBox runs on BoxLang only. The server it deploys is always BoxLang.
 *
 * The supported Databases are: "MySQL8", "PostgreSQL", "MicrosoftSQL", "Oracle", "SQLite"
 *
 * .
 * {code:bash}
 * contentbox install name=MySite databaseType=MySQL8 databaseUsername=root databasePassword=password adminEmail=me@example.com
 * {code}
 *
 * There is no web installer. Give adminEmail (and optionally adminUsername and adminPassword) to set ContentBox up
 * right away, or run `contentbox setup` afterwards.
 *
 **/
component {

	static {
		boxlangVersion    = "1";
		contentboxVersion = "7";
	};

	/**
	 * Install ContentBox on the current working directory with or without a running BoxLang server
	 *
	 * @name The name of the site to build
	 * @boxlangVersion The BoxLang version to deploy on CommandBox: 1, 1.20, 1.20.1 or be
	 * @coldboxPassword The password to root the ColdBox app with
	 * @databaseType The type of database you will be using
	 * @databaseType.optionsUDF completeDatabases
	 * @databaseHost The database host to use, leave empty to use localhost
	 * @databasePort The database port to use, leave empty to default by database type
	 * @databaseUsername The database username to use for the datasource
	 * @databasePassword The database password to use for the datasource
	 * @databaseName The database name to use for the datasource. For SQLite, the path of the database file. Defaults to contentbox or data/contentbox.sqlite
	 * @production Are we installing for development or production, default is for development
	 * @deployServer If true, we will deploy and start the BoxLang server via CommandBox
	 * @verbose Output much more verbose information about the installation process
	 * @contentboxVersion The ContentBox version to install: 7, 7.0.0 or a snapshot
	 * @adminEmail The email of the administrator. Set it to run `contentbox setup` as the last step
	 * @adminUsername The username of the administrator
	 * @adminPassword The password of the administrator, you are asked for it when adminEmail is set and this is left out
	 * @showBanner Show the ContentBox banner, the wizard turns it off because it shows its own
	 **/
	function run(
		required name,
		boxlangVersion  = static.boxlangVersion,
		coldboxPassword = "contentbox",
		required databaseType,
		databaseHost         = "localhost",
		databasePort         = "",
		databaseUsername     = "",
		databasePassword     = "",
		databaseName         = "",
		boolean production   = false,
		boolean deployServer = true,
		boolean verbose      = false,
		contentboxVersion    = static.contentboxVersion,
		adminEmail           = "",
		adminUsername        = "admin",
		adminPassword        = "",
		boolean showBanner   = true
	){
		if ( arguments.showBanner ) {
			banner().render( print, "Installer" );
		}

		var installDir = getCWD();

		// Verify BoxLang version
		if ( !envBuilder().isValidBoxLangVersion( arguments.boxlangVersion ) ) {
			error(
				"The BoxLang version passed (#arguments.boxlangVersion#) is not valid. Use a version like 1, 1.20, 1.20.1 or be"
			);
			return;
		}

		// Verify Databases
		if ( !envBuilder().isValidDatabase( arguments.databaseType ) ) {
			error(
				"The database passed (#arguments.databaseType#) is not valid. Valid choices are #envBuilder().getDatabases().toList( ", " )#"
			);
			return;
		}

		// Server databases need credentials, file based ones (SQLite) don't
		if ( !envBuilder().isFileBased( arguments.databaseType ) ) {
			if ( !len( arguments.databaseUsername ) || !len( arguments.databasePassword ) ) {
				error( "The databaseUsername and databasePassword are required for #arguments.databaseType#" );
				return;
			}
		}
		// Default database name
		if ( !len( arguments.databaseName ) ) {
			arguments.databaseName = envBuilder().getDefaultDatabaseName( arguments.databaseType, installDir );
		}

		// Install the ContentBox site package according to version
		variables.print
			.blueLine( "Starting to install ContentBox..." )
			.line()
			.toConsole();

		command( "install" )
			.params(
				id         = "contentbox-site@#arguments.contentboxVersion#",
				production = arguments.production,
				verbose    = arguments.verbose
			)
			.run();

		// The 7.2.0-snapshot installers put ContentBox in lib/modules/contentbox (CONTENTBOX-1583)
		if ( layout().normalize( installDir ) ) {
			variables.print
				.yellowLine(
					"The installer put ContentBox in lib/modules/contentbox, moved it to modules/contentbox (CONTENTBOX-1583)."
				)
				.toConsole();
		}

		// Seed the BoxLang server to deploy
		if ( arguments.deployServer ) {
			createDeployServer(
				arguments.boxlangVersion,
				arguments.name,
				arguments.databaseType
			);
		}

		// Create the .env
		arguments.installDir = installDir;
		createEnvironment( argumentCollection = arguments );

		// Information about the installation just in case connection details are wrong and the user can recover.
		variables.print
			.greenLine(
				"ContentBox has been installed and configured on disk. We will now verify your database credentials, and install the database migrations."
			)
			.redBoldLine( "Make sure your database (#arguments.databaseName#) has been created!" )
			.redBoldLine(
				"If this process fails, then your database credentials are not correct.  Verify them and make sure they match the ones in the (.env) file we created."
			)
			.redBoldLine(
				"You don't have to run the install again if it fails. You can run the following commands to finish your installation:"
			)
			.redBoldLine( "- migrate install manager='contentbox'" )
			.redBoldLine( "- migrate up manager='contentbox'" );

		// Run the migrations
		runMigrations();

		// Set ContentBox up now, or tell how
		if ( len( arguments.adminEmail ) ) {
			command( "contentbox setup" )
				.params(
					adminEmail    = arguments.adminEmail,
					adminUsername = arguments.adminUsername,
					adminPassword = arguments.adminPassword,
					siteName      = arguments.name,
					// install ran the migrations above
					migrate       = false,
					startServer   = arguments.deployServer,
					showBanner    = false
				)
				.run();
		} else {
			variables.print
				.line()
				.boldRedLine(
					"* ContentBox is not set up yet. There is no web installer: run 'box contentbox setup adminEmail=you@example.com' to create the administrator and the site."
				)
				.line();
		}

		variables.print.greenLine( "√ ContentBox installation is done, enjoy your ContentBox!" );
	}

	private function runMigrations(){
		// Confirm migrations
		variables.print
			.line()
			.blueLine( "Please wait while we install your migrations table..." )
			.toConsole();
		command( "migrate install manager='contentbox'" ).run();
		command( "migrate up manager='contentbox'" ).run();
	}

	/**
	 * Create the the deploy server.json
	 *
	 * @boxlangVersion The BoxLang version to deploy
	 * @name The name of the site to build
	 * @databaseType The database type, so we install the right BoxLang JDBC module
	 */
	private function createDeployServer(
		required boxlangVersion,
		required name,
		required databaseType
	){
		var engine = envBuilder().getEngineID( arguments.boxlangVersion );

		variables.print
			.blueLine( "Starting to seed the BoxLang server (#engine#) to deploy..." )
			.line()
			.toConsole();

		command( "server set name='#arguments.name#'" ).run();
		command( "server set openBrowser=false" ).run();
		command( "server set app.cfengine=#engine#" ).run();
		command( "server set web.rewrites.enable=true" ).run();
		command( "server set jvm.heapsize=768" ).run();

		// BoxLang modules: ORM, CFML compat, mail, pdf, esapi and the JDBC driver of your database
		command(
			"server set scripts.onServerInitialInstall='#envBuilder().getModuleInstallScript( arguments.databaseType )#'"
		).run();

		variables.print
			.greenLine( "√ BoxLang Server Configured!" )
			.line()
			.toConsole();
	}

	/**
	 * Create the .env file
	 */
	private function createEnvironment(
		required name,
		required coldboxPassword,
		required databaseType,
		required databaseHost,
		required databasePort,
		databaseUsername = "",
		databasePassword = "",
		required databaseName,
		required installDir,
		required production
	){
		variables.print
			.blueLine( "Starting to seed the ContentBox runtime environment..." )
			.line()
			.toConsole();

		// File based databases (SQLite) need the folder of the database file to exist
		if ( envBuilder().isFileBased( arguments.databaseType ) ) {
			var dbFolder = getDirectoryFromPath( arguments.databaseName );
			if ( len( dbFolder ) && !directoryExists( dbFolder ) ) {
				directoryCreate( dbFolder, true );
			}
		}

		var env = envBuilder().build(
			template         = fileRead( moduleSettings().templatesPath & "/.env.template" ),
			name             = arguments.name,
			production       = arguments.production,
			coldboxPassword  = arguments.coldboxPassword,
			databaseType     = arguments.databaseType,
			databaseHost     = arguments.databaseHost,
			databasePort     = arguments.databasePort,
			databaseName     = arguments.databaseName,
			databaseUsername = arguments.databaseUsername,
			databasePassword = arguments.databasePassword,
			jwtSecret        = generateSecretKey( "blowfish", 256 )
		);

		// Write it out
		fileWrite(
			arguments.installDir & "/.env",
			env,
			"utf-8"
		);

		variables.print.greenLine( "√ ContentBox Environment Configured!" );
		// Databases that need a specific migrations grammar get told what was set and why
		var grammarNotice = envBuilder().getGrammarNotice( arguments.databaseType );
		if ( len( grammarNotice ) ) {
			variables.print.yellowLine( grammarNotice );
		}
		variables.print.line().toConsole();
	}

	function completeDatabases(){
		return envBuilder().getDatabases();
	}

	/**
	 * The module settings. Fetched on demand, property injection is not reliable on commands.
	 */
	private struct function moduleSettings(){
		return getInstance( dsl = "box:modulesettings:contentbox-cli" );
	}

	/**
	 * The environment builder model: database profiles, .env generation and BoxLang modules.
	 */
	private function envBuilder(){
		return getInstance( "EnvironmentBuilder@contentbox-cli" );
	}

	/**
	 * The install layout model: moves ContentBox to modules/contentbox when the installer put it elsewhere.
	 */
	private function layout(){
		return getInstance( "InstallLayout@contentbox-cli" );
	}

	/**
	 * The banner model: ContentBox ASCII logo with gradient themes.
	 */
	private function banner(){
		return getInstance( "Banner@contentbox-cli" );
	}

}
