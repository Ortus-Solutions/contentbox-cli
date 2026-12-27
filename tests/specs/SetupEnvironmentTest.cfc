component extends="testbox.system.BaseSpec" {

	function run(){
		describe( "SetupEnvironment", function(){
			beforeEach( function(){
				variables.model = new "contentbox-cli.models.SetupEnvironment"();
			} );

			describe( "toVariables", function(){
				it( "maps the options to the CONTENTBOX_ environment variables", function(){
					var vars = model.toVariables( {
						adminUsername : "boss",
						adminEmail    : "boss@example.com",
						adminPassword : "Pw-1-secret",
						siteName      : "My Site"
					} );
					expect( vars ).toBe( {
						"CONTENTBOX_ADMIN_USERNAME" : "boss",
						"CONTENTBOX_ADMIN_EMAIL"    : "boss@example.com",
						"CONTENTBOX_ADMIN_PASSWORD" : "Pw-1-secret",
						"CONTENTBOX_SITE_NAME"      : "My Site"
					} );
				} );

				it( "leaves empty options out so ContentBox uses its defaults", function(){
					var vars = model.toVariables( {
						adminUsername : "boss",
						adminEmail    : "boss@example.com",
						adminPassword : "Pw-1-secret",
						siteName      : "  ",
						siteDomain    : ""
					} );
					expect( vars ).notToHaveKey( "CONTENTBOX_SITE_NAME" );
					expect( vars ).notToHaveKey( "CONTENTBOX_SITE_DOMAIN" );
				} );

				it( "names every missing required option", function(){
					expect( function(){
						model.toVariables( {} );
					} ).toThrow( type = "SetupEnvironment.InvalidOptions", regex = "adminUsername is required.*adminEmail is required.*adminPassword is required" );
				} );

				it( "rejects an email that is not valid", function(){
					expect( function(){
						model.toVariables( { adminUsername : "a", adminEmail : "nope", adminPassword : "Pw-1-secret" } );
					} ).toThrow( type = "SetupEnvironment.InvalidOptions", regex = "not a valid email" );
				} );

				it( "rejects a weak password and says what the rules are", function(){
					[ "sh0rt!A", "alllowercase1!", "ALLUPPERCASE1!", "NoDigitsHere!", "NoSymbols123x" ].each( function( weak ){
						expect( function(){
							model.toVariables( { adminUsername : "a", adminEmail : "a@example.com", adminPassword : weak } );
						} ).toThrow( type = "SetupEnvironment.InvalidOptions", regex = "adminPassword must be at least 8 characters" );
					} );
				} );

				it( "keeps the password exactly as typed and trims the other options", function(){
					var vars = model.toVariables( {
						adminUsername : " boss ",
						adminEmail    : "boss@example.com",
						adminPassword : " Pw-1-secret ",
						siteName      : "  My Site  "
					} );
					expect( vars.CONTENTBOX_ADMIN_PASSWORD ).toBe( " Pw-1-secret " );
					expect( vars.CONTENTBOX_ADMIN_USERNAME ).toBe( "boss" );
					expect( vars.CONTENTBOX_SITE_NAME ).toBe( "My Site" );
				} );

				it( "rejects a value with a line break, it would add lines to the .env", function(){
					expect( function(){
						model.toVariables( {
							adminUsername : "a",
							adminEmail    : "a@example.com",
							adminPassword : "Pw-1-secret",
							siteName      : "x#chr( 10 )#EVIL=1"
						} );
					} ).toThrow( type = "SetupEnvironment.InvalidOptions", regex = "line break" );
				} );
			} );

			describe( "apply", function(){
				it( "replaces a key that is already there", function(){
					var env = model.apply( "A=1#chr( 10 )#CONTENTBOX_ADMIN_USERNAME=old#chr( 10 )#B=2", { "CONTENTBOX_ADMIN_USERNAME" : "new" } );
					expect( env ).toInclude( "CONTENTBOX_ADMIN_USERNAME=new" );
					expect( env ).notToInclude( "=old" );
					expect( env ).toInclude( "A=1" );
					expect( env ).toInclude( "B=2" );
				} );

				it( "adds the keys that are new at the end", function(){
					var env = model.apply( "A=1#chr( 10 )#", { "CONTENTBOX_ADMIN_EMAIL" : "a@example.com" } );
					expect( env ).toInclude( "A=1" );
					expect( env ).toInclude( "CONTENTBOX_ADMIN_EMAIL=a@example.com" );
					expect( find( "A=1", env ) ).toBeLT( find( "CONTENTBOX_ADMIN_EMAIL", env ) );
				} );

				it( "ignores a key that is only in a comment", function(){
					var env = model.apply( "## CONTENTBOX_ADMIN_USERNAME=old", { "CONTENTBOX_ADMIN_USERNAME" : "new" } );
					expect( env ).toInclude( "## CONTENTBOX_ADMIN_USERNAME=old" );
					expect( env ).toInclude( "#chr( 10 )#CONTENTBOX_ADMIN_USERNAME=new" );
				} );

				it( "keeps a value that has an equals sign or a dollar sign", function(){
					var env = model.apply( "", { "CONTENTBOX_ADMIN_PASSWORD" : "a=b$1\\2" } );
					expect( env ).toInclude( "CONTENTBOX_ADMIN_PASSWORD=a=b$1\\2" );
				} );
			} );

			describe( "removeSecrets", function(){
				it( "blanks the admin password and nothing else", function(){
					var env = model.removeSecrets(
						"CONTENTBOX_ADMIN_USERNAME=boss#chr( 10 )#CONTENTBOX_ADMIN_PASSWORD=Pw-1-secret#chr( 10 )#DB_PASSWORD=dbpw#chr( 10 )####chr( 10 )#"
					);
					expect( env ).toInclude( "CONTENTBOX_ADMIN_PASSWORD=#chr( 10 )#" );
					expect( env ).notToInclude( "Pw-1-secret" );
					expect( env ).toInclude( "CONTENTBOX_ADMIN_USERNAME=boss" );
					expect( env ).toInclude( "DB_PASSWORD=dbpw" );
				} );
			} );
		} );
	}

}
