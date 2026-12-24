component extends="testbox.system.BaseSpec" {

	function beforeAll(){
		variables.banner = new "contentbox-cli.models.Banner"();
	}

	function run(){
		describe( "Banner", function(){
			it( "has 12 logo rows and no row is wider than 80 columns", function(){
				var lines = banner.getLines();
				expect( lines ).toHaveLength( 12 );
				lines.each( function( line ){
					expect( len( line ) ).toBeLTE( 80 );
				} );
			} );

			it( "gives every row a color from every theme", function(){
				banner.getThemeNames().each( function( theme ){
					for ( var row = 1; row <= 12; row++ ) {
						expect( banner.getRowColor( row, theme ) ).toMatch( "^color\d+$" );
					}
				} );
			} );

			it( "rejects an unknown theme", function(){
				expect( function(){
					banner.getRowColor( 1, "Nope" );
				} ).toThrow( "InvalidTheme" );
			} );

			it( "renders the logo, the subtitle and returns the theme used", function(){
				var out   = [];
				var print = {};
				print.line = function( text = "", color = "" ){
					out.append( { text : text, color : color } );
					return print;
				};
				print.toConsole = function(){
					return print;
				};

				var used = banner.render( print, "Installer", "Ocean" );

				expect( used ).toBe( "Ocean" );
				expect( out.filter( ( o ) => o.text == banner.getLines()[ 1 ] ) ).toHaveLength( 1 );
				expect( out.filter( ( o ) => find( "Installer", o.text ) ) ).toHaveLength( 1 );
				expect( out.filter( ( o ) => o.color == "color81" ) ).toHaveLength( 2 );
			} );

			it( "picks a random theme when none is given", function(){
				var print = {};
				print.line = function(){
					return print;
				};
				print.toConsole = function(){
					return print;
				};
				expect( banner.getThemeNames() ).toInclude( banner.render( print ) );
			} );
		} );
	}

}
