component extends="contentbox-cli.tests.resources.BaseCommandSpec" {

	function beforeAll(){
		variables.root    = getTempDirectory() & "contentbox-cli-wizard-" & createUUID();
		// A row of the ASCII logo, to count the banners that were printed
		variables.logoRow = new "contentbox-cli.models.Banner"().getLines()[ 1 ];
	}

	function afterAll(){
		if ( directoryExists( variables.root ) ) {
			directoryDelete( variables.root, true );
		}
	}

	function run(){
		describe( "contentbox install-wizard", function(){
			beforeEach( function(){
				variables.site = newSite( root );
			} );

			describe( "a SQLite install with every default", function(){
				beforeEach( function(){
					variables.recorder = recorderFor(
						asks     = [ "MySite", "", "", "", "" ],
						selects  = [ "SQLite", false, "false" ]
					);
					variables.cmd = wizard( recorder );
					cmd.run();
				} );

				it( "asks the questions in order", function(){
					var questions = recorder.getQuestions();
					expect( questions[ 1 ] ).toInclude( "name of the site" );
					expect( questions[ 2 ] ).toInclude( "BoxLang version" );
					expect( questions[ 3 ] ).toInclude( "ColdBox HMVC Reinits" );
					expect( questions[ 4 ] ).toInclude( "What Database" );
					expect( questions[ 5 ] ).toInclude( "path of the database file" );
					expect( questions[ 6 ] ).toInclude( "deploy and start a BoxLang server" );
					expect( questions[ 7 ] ).toInclude( "development or production" );
					expect( questions[ 8 ] ).toInclude( "email of the administrator" );
					expect( questions[ 9 ] ).toInclude( "ContentBox version" );
				} );

				it( "installs the default ContentBox and runs the migrations", function(){
					expect( recorder.getCommandNames() ).toBe( [
						"install",
						"migrate install manager='contentbox'",
						"migrate up manager='contentbox'"
					] );
					expect( recorder.getParams( "install" ).id ).toBe( "contentbox-site@7" );
				} );

				it( "writes the .env with the site name and the default ColdBox password", function(){
					var env = fileRead( site & "/.env" );
					expect( env ).toInclude( "APPNAME=MySite" );
					expect( env ).toInclude( "COLDBOX_REINITPASSWORD=contentbox" );
					expect( env ).toInclude( "DB_DRIVER=sqlite" );
				} );

				it( "shows the banner once, the install does not repeat it", function(){
					var banners = recorder
						.getPrint()
						.getTexts()
						.filter( ( text ) => text == logoRow );
					expect( banners ).toHaveLength( 1 );
				} );
			} );

			describe( "setting ContentBox up", function(){
				it( "leaves the setup for later when no admin email is given", function(){
					var recorder = recorderFor( asks = [ "MySite" ], selects = [ "SQLite", false, "false" ] );
					wizard( recorder ).run();
					expect( recorder.getCommandNames() ).notToInclude( "contentbox setup" );
					expect( recorder.getPrint().printed( "contentbox setup" ) ).toBeTrue();
				} );

				it( "asks for the administrator and runs the setup after the install", function(){
					var recorder = recorderFor(
						asks    = [ "MySite", "", "", "", "me@example.com", "root", "adminpass" ],
						selects = [ "SQLite", true, "false" ]
					);
					wizard( recorder ).run();

					expect( recorder.getCommandNames().last() ).toBe( "contentbox setup" );
					var params = recorder.getParams( "contentbox setup" );
					expect( params.adminEmail ).toBe( "me@example.com" );
					expect( params.adminUsername ).toBe( "root" );
					expect( params.adminPassword ).toBe( "adminpass" );
					expect( params.siteName ).toBe( "MySite" );
					expect( params.migrate ).toBeFalse();
				} );

				it( "hides the administrator password in the summary", function(){
					var recorder = recorderFor(
						asks    = [ "MySite", "", "", "", "me@example.com", "", "adminpass" ],
						selects = [ "SQLite", false, "false" ]
					);
					wizard( recorder ).run();
					var table = recorder.getPrint().getCalls().filter( ( call ) => call.method == "table" ).first();
					var shown = table.arguments.data.reduce( ( map, row ) => {
						map[ row.configuration ] = row.value;
						return map;
					}, {} );
					expect( shown.adminPassword ).toBe( "***" );
				} );
			} );

			it( "passes the BoxLang version, the password and the ContentBox version on", function(){
				var recorder = recorderFor(
					asks    = [ "MySite", "1.20.1", "secret", "", "", "7.2.0-snapshot" ],
					selects = [ "SQLite", false, "true" ]
				);
				wizard( recorder ).run();

				expect( recorder.getParams( "install" ).id ).toBe( "contentbox-site@7.2.0-snapshot" );
				expect( recorder.getParams( "install" ).production ).toBeTrue();
				expect( fileRead( site & "/.env" ) ).toInclude( "COLDBOX_REINITPASSWORD=secret" );
			} );

			it( "asks for the connection details of a database server", function(){
				var recorder = recorderFor(
					asks    = [ "MySite", "", "", "", "", "root", "dbpass", "" ],
					selects = [ "MySQL8", false, "false" ]
				);
				wizard( recorder ).run();

				var questions = recorder.getQuestions();
				expect( questions.filter( ( q ) => q contains "database host" ) ).toHaveLength( 1 );
				expect( questions.filter( ( q ) => q contains "database port" ) ).toHaveLength( 1 );
				expect( questions.filter( ( q ) => q contains "path of the database file" ) ).toBeEmpty();

				var env = fileRead( site & "/.env" );
				expect( env ).toInclude( "DB_USER=root" );
				expect( env ).toInclude( "DB_DATABASE=contentbox" );
				expect( env ).toInclude( "jdbc:mysql://localhost:3306/contentbox" );
			} );

			it( "tells PostgreSQL users about the grammar before they confirm, and nobody else", function(){
				var recorder = recorderFor(
					asks    = [ "MySite", "", "", "", "", "root", "dbpass", "" ],
					selects = [ "PostgreSQL", false, "false" ]
				);
				wizard( recorder ).run();
				expect( recorder.getPrint().printed( "DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli will be set" ) ).toBeTrue();
				expect( recorder.getPrint().printed( "DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli is set" ) ).toBeTrue();

				var mysql = recorderFor(
					asks    = [ "MySite", "", "", "", "", "root", "dbpass", "" ],
					selects = [ "MySQL8", false, "false" ]
				);
				wizard( mysql ).run();
				expect( mysql.getPrint().printed( "DB_GRAMMAR" ) ).toBeFalse();
			} );

			it( "deploys the server when asked to", function(){
				var recorder = recorderFor(
					asks    = [ "MySite", "", "", "", "" ],
					selects = [ "SQLite", true, "false" ]
				);
				wizard( recorder ).run();

				expect( recorder.getCommandNames() ).toInclude( "server set app.cfengine=boxlang@1" );
				// the setup starts it, a site that is not set up has nothing to show
				expect( recorder.getCommandNames() ).notToInclude( "server start" );
			} );

			it( "hides the passwords in the summary", function(){
				var recorder = recorderFor(
					asks    = [ "MySite", "", "topsecret", "", "", "root", "dbpass", "" ],
					selects = [ "MySQL8", false, "false" ]
				);
				wizard( recorder ).run();

				var table = recorder.getPrint().getCalls().filter( ( call ) => call.method == "table" ).first();
				var shown = table.arguments.data.reduce( ( map, row ) => {
					map[ row.configuration ] = row.value;
					return map;
				}, {} );
				expect( shown.coldboxPassword ).toBe( "***" );
				expect( shown.databasePassword ).toBe( "***" );
				expect( shown.databaseUsername ).toBe( "root" );
				expect( shown.name ).toBe( "MySite" );
			} );

			it( "installs nothing when you do not confirm", function(){
				var recorder = recorderFor(
					asks     = [ "MySite", "", "", "", "" ],
					selects  = [ "SQLite", false, "false" ],
					confirms = [ false ]
				);
				wizard( recorder ).run();

				expect( recorder.getCommands() ).toBeEmpty();
				expect( recorder.getPrint().printed( "No problem" ) ).toBeTrue();
				expect( fileExists( site & "/.env" ) ).toBeFalse();
			} );

			describe( "answers it refuses", function(){
				it( "an empty site name", function(){
					var recorder = recorderFor( asks = [ "" ] );
					expect( function(){
						wizard( recorder ).run();
					} ).toThrow( type = "CommandError", regex = "valid site name" );
					expect( recorder.getCommands() ).toBeEmpty();
				} );

				it( "a BoxLang version that is not valid", function(){
					var recorder = recorderFor( asks = [ "MySite", "banana" ] );
					expect( function(){
						wizard( recorder ).run();
					} ).toThrow( type = "CommandError", regex = "valid BoxLang version" );
					expect( recorder.getCommands() ).toBeEmpty();
				} );

				it( "an empty database username", function(){
					var recorder = recorderFor(
						asks    = [ "MySite", "", "", "", "", "" ],
						selects = [ "PostgreSQL" ]
					);
					expect( function(){
						wizard( recorder ).run();
					} ).toThrow( type = "CommandError", regex = "username" );
					expect( recorder.getCommands() ).toBeEmpty();
				} );

				it( "an empty database password", function(){
					var recorder = recorderFor(
						asks    = [ "MySite", "", "", "", "", "dbuser", "" ],
						selects = [ "PostgreSQL" ]
					);
					expect( function(){
						wizard( recorder ).run();
					} ).toThrow( type = "CommandError", regex = "password" );
					expect( recorder.getCommands() ).toBeEmpty();
				} );
			} );
		} );
	}

	private function recorderFor(
		array asks     = [],
		array selects  = [],
		array confirms = [ true ]
	){
		return new "contentbox-cli.tests.resources.CommandRecorder"( argumentCollection = arguments );
	}

	private function wizard( required recorder ){
		return buildCommand(
			"contentbox-cli.commands.contentbox.install-wizard",
			variables.site,
			arguments.recorder
		);
	}

}
