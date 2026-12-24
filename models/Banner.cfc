/**
 * Renders the ContentBox ASCII art banner with a gradient color theme.
 *
 * The logo lines and the gradient math live here so they can be unit tested.
 * The commands only call render() with CommandBox's print helper.
 */
component singleton {

	// Two stacked blocks: CONTENT on top, BOX below. Each block has 6 rows.
	variables.LOGO = [
		" ██████╗ ██████╗ ███╗   ██╗████████╗███████╗███╗   ██╗████████╗",
		"██╔════╝██╔═══██╗████╗  ██║╚══██╔══╝██╔════╝████╗  ██║╚══██╔══╝",
		"██║     ██║   ██║██╔██╗ ██║   ██║   █████╗  ██╔██╗ ██║   ██║   ",
		"██║     ██║   ██║██║╚██╗██║   ██║   ██╔══╝  ██║╚██╗██║   ██║   ",
		"╚██████╗╚██████╔╝██║ ╚████║   ██║   ███████╗██║ ╚████║   ██║   ",
		" ╚═════╝ ╚═════╝ ╚═╝  ╚═══╝   ╚═╝   ╚══════╝╚═╝  ╚═══╝   ╚═╝   ",
		"██████╗  ██████╗ ██╗  ██╗",
		"██╔══██╗██╔═══██╗╚██╗██╔╝",
		"██████╔╝██║   ██║ ╚███╔╝ ",
		"██╔══██╗██║   ██║ ██╔██╗ ",
		"██████╔╝╚██████╔╝██╔╝ ██╗",
		"╚═════╝  ╚═════╝ ╚═╝  ╚═╝"
	];

	// Six colors per theme, each color covers two rows of the logo
	variables.THEMES = {
		"Ocean"  : [ "color81", "color75", "color69", "color63", "color57", "color21" ],
		"Fire"   : [ "color196", "color160", "color124", "color88", "color52", "color88" ],
		"Sunset" : [ "color214", "color208", "color202", "color196", "color160", "color124" ],
		"Purple" : [ "color213", "color177", "color141", "color105", "color69", "color39" ],
		"Mint"   : [ "color158", "color122", "color86", "color50", "color44", "color38" ],
		"Forest" : [ "color154", "color148", "color142", "color106", "color70", "color34" ],
		"Gold"   : [ "color226", "color220", "color214", "color208", "color172", "color136" ]
	};

	/**
	 * The logo rows, top to bottom
	 */
	array function getLines(){
		return variables.LOGO;
	}

	/**
	 * The names of the available gradient themes
	 */
	array function getThemeNames(){
		return structKeyArray( variables.THEMES ).sort( "text" );
	}

	/**
	 * Get the color of a logo row for a theme
	 *
	 * @row The 1-based row of the logo
	 * @theme A theme name from getThemeNames()
	 */
	string function getRowColor( required numeric row, required string theme ){
		if ( !variables.THEMES.keyExists( arguments.theme ) ) {
			throw( type = "InvalidTheme", message = "Unknown banner theme [#arguments.theme#]" );
		}
		return variables.THEMES[ arguments.theme ][ ceiling( arguments.row / 2 ) ];
	}

	/**
	 * Print the banner with CommandBox's print helper
	 *
	 * @print The CommandBox print helper
	 * @subTitle Optional text printed in a block under the logo
	 * @theme Optional theme name, a random one is used when empty
	 *
	 * @return The theme that was used
	 */
	string function render(
		required print,
		string subTitle = "",
		string theme    = ""
	){
		var names     = getThemeNames();
		var themeName = len( arguments.theme ) ? arguments.theme : names[ randRange( 1, names.len() ) ];

		arguments.print.line();
		variables.LOGO.each( ( line, row ) => {
			print.line( line, getRowColor( row, themeName ) );
		} );

		if ( len( arguments.subTitle ) ) {
			var blockWidth = 48;
			var padding    = blockWidth - 4 - len( arguments.subTitle );
			var leftPad    = int( padding / 2 );
			var indent     = repeatString( " ", 8 );
			var accent     = getRowColor( 12, themeName );

			arguments.print
				.line( indent & repeatString( "▄", blockWidth ), accent )
				.line(
					indent & "██" & repeatString( " ", leftPad ) & arguments.subTitle & repeatString( " ", padding - leftPad ) & "██",
					"white"
				)
				.line( indent & repeatString( "▀", blockWidth ), accent );
		}

		arguments.print.line().toConsole();
		return themeName;
	}

}
