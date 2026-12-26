component extends="contentbox-cli.tests.resources.BaseCommandSpec" {

	function beforeAll(){
		variables.root = getTempDirectory() & "contentbox-cli-install-" & createUUID();
		// A row of the ASCII logo, to tell if the banner was printed
		variables.logoRow = new "contentbox-cli.models.Banner"().getLines()[ 1 ];
	}

	function afterAll(){
		if ( directoryExists( variables.root ) ) {
			directoryDelete( variables.root, true );
		}
	}

	function run(){
		describe( "contentbox install", function(){
			beforeEach( function(){
				variables.site     = newSite( root );
				variables.recorder = new "contentbox-cli.tests.resources.CommandRecorder"();
				variables.cmd      = buildCommand(
					"contentbox-cli.commands.contentbox.install",
					site,
					recorder
				);
			} );

			describe( "validation", function(){
				it( "rejects a BoxLang version that is not valid", function(){
					expect( function(){
						cmd.run(
							name            = "MySite",
							databaseType    = "SQLite",
							boxlangVersion  = "banana"
						);
					} ).toThrow( type = "CommandError", regex = "BoxLang version" );
					expect( recorder.getCommands() ).toBeEmpty();
				} );

				it( "rejects a database that is not supported", function(){
					expect( function(){
						cmd.run( name = "MySite", databaseType = "HyperSonicSQL" );
					} ).toThrow( type = "CommandError", regex = "not valid" );
					expect( recorder.getCommands() ).toBeEmpty();
				} );

				it( "asks for credentials on a database server", function(){
					[ "MySQL8", "PostgreSQL", "MicrosoftSQL", "Oracle" ].each( function( db ){
						expect( function(){
							cmd.run( name = "MySite", databaseType = db );
						} ).toThrow( type = "CommandError", regex = "databaseUsername and databasePassword" );
					} );
					expect( recorder.getCommands() ).toBeEmpty();
				} );

				it( "does not need credentials for SQLite", function(){
					expect( function(){
						cmd.run(
							name         = "MySite",
							databaseType = "SQLite",
							deployServer = false
						);
					} ).notToThrow();
				} );
			} );

			describe( "the install", function(){
				it( "installs the installer, then runs the migrations, in that order", function(){
					cmd.run(
						name         = "MySite",
						databaseType = "SQLite",
						deployServer = false
					);

					expect( recorder.getCommandNames() ).toBe( [
						"install",
						"migrate install manager='contentbox'",
						"migrate up manager='contentbox'"
					] );
				} );

				it( "installs the default ContentBox version", function(){
					cmd.run(
						name         = "MySite",
						databaseType = "SQLite",
						deployServer = false
					);

					var params = recorder.getParams( "install" );
					expect( params.id ).toBe( "contentbox-installer@7" );
					expect( params.production ).toBeFalse();
					expect( params.verbose ).toBeFalse();
				} );

				it( "installs the ContentBox version asked for", function(){
					cmd.run(
						name              = "MySite",
						databaseType      = "SQLite",
						deployServer      = false,
						contentboxVersion = "7.2.0-snapshot",
						production        = true,
						verbose           = true
					);

					var params = recorder.getParams( "install" );
					expect( params.id ).toBe( "contentbox-installer@7.2.0-snapshot" );
					expect( params.production ).toBeTrue();
					expect( params.verbose ).toBeTrue();
				} );

				it( "writes a SQLite .env with the site name and a database file in the site", function(){
					cmd.run(
						name            = "MySite",
						databaseType    = "SQLite",
						deployServer    = false,
						coldboxPassword = "secret"
					);

					var env = fileRead( site & "/.env" );
					expect( env ).toInclude( "APPNAME=MySite" );
					expect( env ).toInclude( "COLDBOX_REINITPASSWORD=secret" );
					expect( env ).toInclude( "DB_DRIVER=sqlite" );
					expect( env ).toInclude( "DB_CLASS=org.sqlite.JDBC" );
					expect( env ).toInclude( site );
					expect( directoryExists( site & "/data" ) ).toBeTrue();
				} );

				it( "writes the connection details of a database server into the .env", function(){
					cmd.run(
						name             = "MySite",
						databaseType     = "PostgreSQL",
						databaseHost     = "db.example.com",
						databaseUsername = "dbuser",
						databasePassword = "dbpass",
						databaseName     = "mysite",
						deployServer     = false
					);

					var env = fileRead( site & "/.env" );
					expect( env ).toInclude( "DB_DRIVER=PostgreSQL" );
					expect( env ).toInclude( "DB_USER=dbuser" );
					expect( env ).toInclude( "DB_DATABASE=mysite" );
					expect( env ).toInclude( "jdbc:postgresql://db.example.com:5432/mysite" );
					expect( env ).toInclude( "DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli" );
				} );

				it( "tells PostgreSQL users that DB_GRAMMAR was set, and nobody else", function(){
					cmd.run(
						name             = "MySite",
						databaseType     = "PostgreSQL",
						databaseUsername = "dbuser",
						databasePassword = "dbpass",
						deployServer     = false
					);
					expect( recorder.getPrint().printed( "DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli is set" ) ).toBeTrue();
				} );

				it( "does not mention a grammar for SQLite", function(){
					cmd.run( name = "MySite", databaseType = "SQLite", deployServer = false );
					expect( recorder.getPrint().printed( "DB_GRAMMAR" ) ).toBeFalse();
				} );

				it( "moves ContentBox to modules when the installer put it in lib/modules", function(){
					// The installer is stubbed, so put its output where the 7.2.0-snapshot installers do
					directoryCreate( site & "/lib/modules/contentbox", true );

					cmd.run(
						name         = "MySite",
						databaseType = "SQLite",
						deployServer = false
					);

					expect( directoryExists( site & "/modules/contentbox" ) ).toBeTrue();
					expect( directoryExists( site & "/lib/modules/contentbox" ) ).toBeFalse();
					expect( recorder.getPrint().printed( "moved it to modules/contentbox" ) ).toBeTrue();
				} );

				it( "does not deploy a server when deployServer is false", function(){
					cmd.run(
						name         = "MySite",
						databaseType = "SQLite",
						deployServer = false
					);

					expect( recorder.getCommandNames().filter( ( name ) => name contains "server" ) ).toBeEmpty();
					expect( recorder.getPrint().printed( "did not deploy a server" ) ).toBeTrue();
				} );

				it( "configures the BoxLang server and starts it when deployServer is true", function(){
					cmd.run(
						name         = "MySite",
						databaseType = "SQLite",
						deployServer = true
					);

					var names = recorder.getCommandNames();
					expect( names ).toInclude( "server set name='MySite'" );
					expect( names ).toInclude( "server set app.cfengine=boxlang@1" );
					expect( names ).toInclude( "server set web.rewrites.enable=true" );
					expect( names.filter( ( name ) => name contains "onServerInitialInstall" ).first() ).toInclude( "bx-sqlite" );
					expect( names ).toInclude( "server start" );
					expect( names ).toInclude( "server open" );
					// The server is configured before the migrations, and started after them
					expect( names.find( "server set name='MySite'" ) ).toBeLT( names.find( "migrate up manager='contentbox'" ) );
					expect( names.find( "migrate up manager='contentbox'" ) ).toBeLT( names.find( "server start" ) );
				} );
			} );

			describe( "the banner", function(){
				it( "shows the ContentBox banner by default", function(){
					cmd.run(
						name         = "MySite",
						databaseType = "SQLite",
						deployServer = false
					);

					expect( recorder.getPrint().printed( logoRow ) ).toBeTrue();
				} );

				it( "does not show it when showBanner is false", function(){
					cmd.run(
						name         = "MySite",
						databaseType = "SQLite",
						deployServer = false,
						showBanner   = false
					);

					expect( recorder.getPrint().printed( logoRow ) ).toBeFalse();
				} );
			} );

			it( "offers the supported databases for completion", function(){
				expect( cmd.completeDatabases().sort( "text" ) ).toBe( [
					"MicrosoftSQL",
					"MySQL8",
					"Oracle",
					"PostgreSQL",
					"SQLite"
				] );
			} );
		} );
	}

}
