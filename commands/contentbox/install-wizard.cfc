/**
 * A CLI based ContentBox installer Wizard.
 *
 * This will ask you step by step all the necesssary information to install ContentBox.
 *
 * ContentBox runs on BoxLang only.
 * The supported Databases are: "MySQL8", "PostgreSQL", "MicrosoftSQL", "Oracle", "SQLite"
 *
 * .
 * {code:bash}
 * contentbox install-wizard
 * {code}
 *
 **/
component extends="install" {

	/**
	 * Install a ContentBox instance on the current working directory
	 **/
	function run(){
		banner().render( print, "Install Wizard" );

		var args = {};

		args.name = ask( "What is the name of the site you want to create? " );
		if ( !args.name.len() ) {
			error( "Please enter a valid site name" )
		}

		args.boxlangVersion = ask(
			"Enter the BoxLang version to deploy: 1, 1.20.1 or be (Leave empty to use the default)? "
		);
		if ( !args.boxlangVersion.len() ) {
			args.delete( "boxlangVersion" );
		} else if ( !envBuilder().isValidBoxLangVersion( args.boxlangVersion ) ) {
			error( "Please enter a valid BoxLang version like 1, 1.20.1 or be" );
		}

		args.coldboxPassword = ask(
			message = "Enter the password for the ColdBox HMVC Reinits (Leave empty to use 'contentbox')? ",
			mask    = "*"
		);
		if ( !args.coldboxPassword.len() ) {
			args.coldboxPassword = "contentbox";
		}

		args.databaseType = multiSelect()
			.setQuestion( "What Database will you be using? " )
			.setOptions( [
				{
					display  : "MySQL 8+",
					value    : "MySQL8",
					selected : true
				},
				{
					display : "PostgreSQL",
					value   : "PostgreSQL"
				},
				{
					display : "Microsoft SQL Server",
					value   : "MicrosoftSQL"
				},
				{ display : "Oracle", value : "Oracle" },
				{ display : "SQLite", value : "SQLite" }
			] )
			.ask();

		if ( envBuilder().isFileBased( args.databaseType ) ) {
			// File based databases have no host, port or credentials
			args.databaseName = ask(
				"Enter the path of the database file (Leave empty to use 'data/contentbox.sqlite' in the install folder) ? "
			)
			if ( !args.databaseName.len() ) {
				args.delete( "databaseName" );
			}
		} else {
			args.databaseHost = ask( "Enter the database host (Leave empty to use 'localhost') ? " )
			if ( !args.databaseHost.len() ) {
				args.databaseHost = "localhost";
			}

			args.databasePort = ask(
				"Enter the database port (Leave empty to use the default for #args.databaseType#) ? "
			)
			if ( !args.databasePort.len() ) {
				args.databasePort = "";
			}

			args.databaseUsername = ask( "Enter the database username to use for the connection? " )
			if ( !args.databaseUsername.len() ) {
				error( "You must enter a username to continue" );
			}

			args.databasePassword = ask(
				message = "Enter the database password to use for the connection? ",
				mask    = "*"
			)
			if ( !args.databasePassword.len() ) {
				error( "You must enter a password to continue" );
			}

			args.databaseName = ask(
				"Enter the database name to use for the connection (Leave empty to use 'contentbox') ? "
			)
			if ( !args.databaseName.len() ) {
				args.databaseName = "contentbox";
			}
		}

		var serverEngine  = envBuilder().getEngineID( args.keyExists( "boxlangVersion" ) ? args.boxlangVersion : "1" );
		args.deployServer = multiSelect()
			.setQuestion(
				"Do you want us to deploy and start a BoxLang server (#serverEngine#) on CommandBox for you? "
			)
			.setOptions( [
				{
					display  : "Yes",
					value    : true,
					selected : true
				},
				{ display : "False", value : false }
			] )
			.ask();

		args.production = multiSelect()
			.setQuestion( "Is this a development or production site? " )
			.setOptions( [
				{
					display  : "Development",
					value    : "false",
					selected : true
				},
				{
					display : "Production",
					value   : "true"
				}
			] )
			.ask();

		args.adminEmail = ask( "Enter the email of the administrator to set ContentBox up now (Leave empty to run 'contentbox setup' later)? " );
		if ( !args.adminEmail.len() ) {
			args.delete( "adminEmail" );
		} else {
			args.adminUsername = ask( "Enter the username of the administrator (Leave empty to use 'admin')? " );
			if ( !args.adminUsername.len() ) {
				args.adminUsername = "admin";
			}
			args.adminPassword = ask(
				message = "Enter the password of the administrator? ",
				mask    = "*"
			);
			if ( !args.adminPassword.len() ) {
				error( "You must enter a password to continue" );
			}
		}

		args.contentboxVersion = ask( "Enter the ContentBox version to use or leave empty to use the default? " )
		if ( !args.contentboxVersion.len() ) {
			args.delete( "contentboxVersion" );
		}

		print.blueLine( "We are ready to install ContentBox for you with the following configuration: " );
		print.table(
			headerNames: [ "Configuration", "Value" ],
			data       = args.reduce( ( results, k, v ) => {
				results.append( {
					configuration : k,
					value         : ( len( v ) ? ( findNoCase( "Password", k ) GT 0 ? "***" : v ) : "[default]" )
				} );
				return results;
			}, [] )
		);
		var grammarNotice = envBuilder().getGrammarNotice( args.databaseType, false );
		if ( len( grammarNotice ) ) {
			print.yellowLine( grammarNotice );
		}
		if ( confirm( "Do you wish to continue? [y/n]" ) ) {
			args.showBanner = false;
			return super.run( argumentCollection = args );
		} else {
			print.redLine( "No problem, see ya laterz!" );
		}
	}

}
