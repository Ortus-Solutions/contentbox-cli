component extends="contentbox-cli.tests.resources.BaseCommandSpec" {

	function beforeAll(){
		variables.root = getTempDirectory() & "contentbox-cli-setup-" & createUUID();
	}

	function afterAll(){
		if ( directoryExists( variables.root ) ) {
			directoryDelete( variables.root, true );
		}
	}

	function run(){
		describe( "contentbox setup", function(){
			beforeEach( function(){
				variables.site     = newSite( root );
				variables.recorder = new "contentbox-cli.tests.resources.CommandRecorder"();
				variables.cmd      = buildCommand( "contentbox-cli.commands.contentbox.setup", site, recorder );
				fileWrite( site & "/.env", "APPNAME=MySite#chr( 10 )#DB_PASSWORD=dbpw#chr( 10 )#CONTENTBOX_ADMIN_PASSWORD=#chr( 10 )#" );
			} );

			it( "needs a site with a .env", function(){
				fileDelete( site & "/.env" );
				expect( function(){
					cmd.run( adminEmail = "me@example.com", adminPassword = "Pw-1-secret" );
				} ).toThrow( type = "CommandError", regex = "no \.env" );
			} );

			it( "refuses an email that is not valid before it touches anything", function(){
				expect( function(){
					cmd.run( adminEmail = "nope", adminPassword = "Pw-1-secret" );
				} ).toThrow( type = "CommandError", regex = "not a valid email" );
				expect( recorder.getCommands() ).toBeEmpty();
				expect( fileRead( site & "/.env" ) ).notToInclude( "nope" );
			} );

			it( "refuses a weak password before it touches anything", function(){
				expect( function(){
					cmd.run( adminEmail = "me@example.com", adminPassword = "weak" );
				} ).toThrow( type = "CommandError", regex = "adminPassword must be at least 8 characters" );
				expect( recorder.getCommands() ).toBeEmpty();
				expect( fileRead( site & "/.env" ) ).notToInclude( "weak" );
			} );

			it( "asks for the password, masked, when it is left out", function(){
				var recorder = new "contentbox-cli.tests.resources.CommandRecorder"( asks = [ "Typed-Pw-1" ] );
				var cmd      = buildCommand( "contentbox-cli.commands.contentbox.setup", site, recorder );
				cmd.run( adminEmail = "me@example.com" );
				expect( recorder.getQuestions()[ 1 ] ).toInclude( "password" );
			} );

			it( "migrates, writes the options, starts the server and opens the admin, in that order", function(){
				cmd.run( adminEmail = "me@example.com", adminUsername = "boss", adminPassword = "Pw-1-secret", siteName = "My Site" );
				expect( recorder.getCommandNames() ).toBe( [
					"migrate install manager='contentbox'",
					"migrate up manager='contentbox'",
					"server stop",
					"server start",
					"server open"
				] );
				expect( recorder.getParams( "server open" ).URI ).toBe( "/cbadmin" );
			} );

			it( "writes the options to the .env, then removes the password once the site is up", function(){
				cmd.run( adminEmail = "me@example.com", adminUsername = "boss", adminPassword = "Pw-1-secret", siteName = "My Site" );
				var env = fileRead( site & "/.env" );
				expect( env ).toInclude( "CONTENTBOX_ADMIN_USERNAME=boss" );
				expect( env ).toInclude( "CONTENTBOX_ADMIN_EMAIL=me@example.com" );
				expect( env ).toInclude( "CONTENTBOX_SITE_NAME=My Site" );
				expect( env ).toInclude( "CONTENTBOX_ADMIN_PASSWORD=#chr( 10 )#" );
				expect( env ).notToInclude( "Pw-1-secret" );
				// the rest of the .env is untouched
				expect( env ).toInclude( "APPNAME=MySite" );
				expect( env ).toInclude( "DB_PASSWORD=dbpw" );
			} );

			it( "keeps the password in the .env when the site never answers, and says so", function(){
				cmd.$( "waitForSite", false );
				expect( function(){
					cmd.run( adminEmail = "me@example.com", adminPassword = "Pw-1-secret", timeout = 1 );
				} ).toThrow( type = "CommandError", regex = "did not answer.*remove CONTENTBOX_ADMIN_PASSWORD" );
				expect( fileRead( site & "/.env" ) ).toInclude( "CONTENTBOX_ADMIN_PASSWORD=Pw-1-secret" );
			} );

			it( "skips the migrations when asked to", function(){
				cmd.run( adminEmail = "me@example.com", adminPassword = "Pw-1-secret", migrate = false );
				expect( recorder.getCommandNames() ).notToInclude( "migrate up manager='contentbox'" );
			} );

			it( "only writes the .env when the server is not started", function(){
				cmd.run( adminEmail = "me@example.com", adminPassword = "Pw-1-secret", startServer = false );
				expect( recorder.getCommandNames() ).notToInclude( "server start" );
				expect( fileRead( site & "/.env" ) ).toInclude( "CONTENTBOX_ADMIN_PASSWORD=Pw-1-secret" );
				expect( recorder.getPrint().printed( "remove the admin password" ) ).toBeTrue();
			} );
		} );
	}

}
