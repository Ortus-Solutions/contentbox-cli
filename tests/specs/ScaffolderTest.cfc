component extends="testbox.system.BaseSpec" {

	function beforeAll(){
		variables.scaffolder = new "contentbox-cli.models.Scaffolder"();
		variables.root       = getTempDirectory() & "contentbox-cli-scaffolder-" & createUUID();
	}

	function afterAll(){
		if ( directoryExists( variables.root ) ) {
			directoryDelete( variables.root, true );
		}
	}

	function run(){
		describe( "Scaffolder", function(){
			beforeEach( function(){
				variables.dir = variables.root & "/" & createUUID();
			} );

			describe( "templates and defaults", function(){
				it( "ships the module, theme and widget templates inside this CLI", function(){
					var path = scaffolder.getTemplatesPath();
					expect( fileExists( path & "/modules/ModuleConfig.cfc" ) ).toBeTrue();
					expect( fileExists( path & "/modules/ModuleConfigScript.cfc" ) ).toBeTrue();
					expect( fileExists( path & "/widgets/Widget.cfc" ) ).toBeTrue();
					expect( fileExists( path & "/themes/Theme.cfc" ) ).toBeTrue();
				} );

				it( "creates assets where ContentBox loads custom ones from", function(){
					expect( scaffolder.getDefaultDirectory( "module" ) ).toBe( "modules_app/contentbox-custom/_modules" );
					expect( scaffolder.getDefaultDirectory( "theme" ) ).toBe( "modules_app/contentbox-custom/_themes" );
					expect( scaffolder.getDefaultDirectory( "widget" ) ).toBe( "modules_app/contentbox-custom/_widgets" );
				} );

				it( "rejects an unknown type", function(){
					expect( function(){
						scaffolder.getDefaultDirectory( "plugin" );
					} ).toThrow( "InvalidType" );
				} );
			} );

			describe( "names and tokens", function(){
				it( "accepts letters, numbers, underscores and dashes", function(){
					[ "Hello", "my_widget", "my-theme", "Widget2" ].each( function( name ){
						expect( function(){
							scaffolder.validateName( name );
						} ).notToThrow();
					} );
				} );

				it( "rejects names that are not safe as a folder or component name", function(){
					[ "", "2cool", "my widget", "a/b", "..", "a.b", "../x" ].each( function( name ){
						expect( function(){
							scaffolder.validateName( name );
						} ).toThrow( "InvalidName" );
					} );
				} );

				it( "replaces every token ignoring case and leaves the rest alone", function(){
					var result = scaffolder.replaceTokens(
						"@Name@ and @name@ by @author@ @unknown@",
						{ name : "Cool", author : "Me" }
					);
					expect( result ).toBe( "Cool and Cool by Me @unknown@" );
				} );
			} );

			describe( "createWidget", function(){
				it( "writes the widget component with its properties and creates the folder", function(){
					var created = scaffolder.createWidget(
						name        = "Hola",
						directory   = dir,
						description = "Says hello",
						version     = "2.1.0",
						author      = "Me",
						authorURL   = "https://example.com",
						icon        = "star"
					);

					expect( created ).toBe( [ dir & "/Hola.cfc" ] );
					var code = fileRead( dir & "/Hola.cfc" );
					expect( code ).toInclude( 'component extends="contentbox.models.ui.BaseWidget"' );
					expect( code ).toInclude( 'setName( "Hola" )' );
					expect( code ).toInclude( 'setVersion( "2.1.0" )' );
					expect( code ).toInclude( 'setDescription( "Says hello" )' );
					expect( code ).toInclude( 'setAuthor( "Me" )' );
					expect( code ).toInclude( 'setAuthorURL( "https://example.com" )' );
					expect( code ).toInclude( 'setIcon( "star" )' );
					expect( code ).notToMatch( "@\w+@" );
				} );

				it( "accepts a directory with a trailing slash", function(){
					var created = scaffolder.createWidget( name = "Slash", directory = dir & "/" );
					expect( created ).toBe( [ dir & "/Slash.cfc" ] );
				} );

				it( "does not overwrite a widget", function(){
					scaffolder.createWidget( name = "Twice", directory = dir );
					expect( function(){
						scaffolder.createWidget( name = "Twice", directory = dir );
					} ).toThrow( "TargetExists" );
				} );

				it( "rejects an invalid name before writing anything", function(){
					expect( function(){
						scaffolder.createWidget( name = "bad name", directory = dir );
					} ).toThrow( "InvalidName" );
					expect( directoryExists( dir ) ).toBeFalse();
				} );
			} );

			describe( "createTheme", function(){
				it( "creates the mandatory layouts, views and templates", function(){
					scaffolder.createTheme( name = "Fresh", directory = dir );
					var theme = dir & "/Fresh";

					[
						"Theme.cfc",
						"layouts/blog.cfm",
						"layouts/pages.cfm",
						"views/archives.cfm",
						"views/entry.cfm",
						"views/error.cfm",
						"views/index.cfm",
						"views/page.cfm",
						"views/notfound.cfm",
						"views/_includes.cfm",
						"views/_header.cfm",
						"views/_footer.cfm",
						"templates/category.cfm",
						"templates/comment.cfm",
						"templates/entry.cfm"
					].each( function( file ){
						expect( fileExists( theme & "/" & file ) ).toBeTrue( "missing " & file );
					} );
				} );

				it( "fills the descriptor and leaves no token behind", function(){
					var created = scaffolder.createTheme(
						name        = "Fresh",
						directory   = dir,
						description = "A fresh look",
						version     = "3.0.0",
						author      = "Me",
						authorURL   = "https://example.com"
					);

					var descriptor = fileRead( dir & "/Fresh/Theme.cfc" );
					expect( descriptor ).toMatch( 'this\.name\s*=\s*"Fresh"' );
					expect( descriptor ).toMatch( 'this\.description\s*=\s*"A fresh look"' );
					expect( descriptor ).toMatch( 'this\.version\s*=\s*"3\.0\.0"' );
					expect( descriptor ).toMatch( 'this\.author\s*=\s*"Me"' );
					expect( descriptor ).toMatch( 'this\.authorURL\s*=\s*"https://example.com"' );

					expect( created ).toInclude( dir & "/Fresh/Theme.cfc" );
					created.each( function( file ){
						expect( fileRead( file ) ).notToMatch( "@(name|description|version|author|authorURL)@" );
					} );
				} );

				it( "does not overwrite a theme", function(){
					scaffolder.createTheme( name = "Twice", directory = dir );
					expect( function(){
						scaffolder.createTheme( name = "Twice", directory = dir );
					} ).toThrow( "TargetExists" );
				} );
			} );

			describe( "createModule", function(){
				it( "reads the templates from this CLI and fills the module config", function(){
					scaffolder.createModule(
						name         = "myModule",
						directory    = dir,
						author       = "Me",
						authorURL    = "https://example.com",
						description  = "Does things",
						version      = "1.2.3",
						dependencies = "contentbox,cbmessagebox"
					);

					var config = fileRead( dir & "/myModule/ModuleConfig.cfc" );
					expect( config ).toMatch( 'this\.title\s*=\s*"myModule"' );
					expect( config ).toMatch( 'this\.author\s*=\s*"Me"' );
					expect( config ).toMatch( 'this\.version\s*=\s*"1\.2\.3"' );
					expect( config ).toMatch( 'this\.cfmapping\s*=\s*"myModule"' );
					expect( config ).toMatch( 'this\.modelNamespace\s*=\s*"myModule"' );
					expect( config ).toInclude( '["contentbox","cbmessagebox"]' );
				} );

				it( "keeps the script handler and drops the tag one by default", function(){
					scaffolder.createModule( name = "scripted", directory = dir );
					var module = dir & "/scripted";

					expect( fileExists( module & "/handlers/Home.cfc" ) ).toBeTrue();
					expect( fileExists( module & "/handlers/HomeScript.cfc" ) ).toBeFalse();
					expect( fileExists( module & "/ModuleConfigScript.cfc" ) ).toBeFalse();
					expect( fileRead( module & "/handlers/Home.cfc" ) ).toInclude( "function" );
				} );

				it( "keeps the tag handler when script is false", function(){
					scaffolder.createModule( name = "tagged", directory = dir, script = false );
					var module = dir & "/tagged";

					expect( fileExists( module & "/handlers/Home.cfc" ) ).toBeTrue();
					expect( fileExists( module & "/handlers/HomeScript.cfc" ) ).toBeFalse();
					expect( fileExists( module & "/ModuleConfig.cfc" ) ).toBeTrue();
					expect( fileExists( module & "/ModuleConfigScript.cfc" ) ).toBeFalse();
				} );

				it( "does not overwrite a module", function(){
					scaffolder.createModule( name = "twice", directory = dir );
					expect( function(){
						scaffolder.createModule( name = "twice", directory = dir );
					} ).toThrow( "TargetExists" );
				} );
			} );
		} );
	}

}
