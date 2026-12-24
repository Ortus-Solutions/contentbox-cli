/**
 * Puts a freshly installed ContentBox where the rest of the site expects it.
 *
 * The 7.2.0-snapshot installers install the contentbox package in `lib/modules/contentbox` (CONTENTBOX-1583),
 * but ColdBox loads it from `modules/contentbox`. This moves it. When the installer is fixed, ContentBox is
 * already in `modules/contentbox`, nothing matches and this does nothing.
 */
component singleton {

	variables.WRONG_PATH = "lib/modules/contentbox";
	variables.RIGHT_PATH = "modules/contentbox";

	/**
	 * Moves ContentBox from lib/modules/contentbox to modules/contentbox when the installer put it in the wrong
	 * place, and fixes the install path in the site's box.json so a later `box install` agrees.
	 *
	 * @installDir The root of the site, the folder the installer ran in
	 *
	 * @return True when ContentBox was moved
	 */
	boolean function normalize( required installDir ){
		var root  = reReplace( arguments.installDir, "[/\\]+$", "" );
		var wrong = root & "/" & variables.WRONG_PATH;
		var right = root & "/" & variables.RIGHT_PATH;

		if ( !directoryExists( wrong ) || directoryExists( right ) ) {
			return false;
		}

		if ( !directoryExists( root & "/modules" ) ) {
			directoryCreate( root & "/modules", true );
		}
		directoryMove( wrong, right );
		fixBoxJson( root & "/box.json" );

		return true;
	}

	/**
	 * The installer box.json says `"contentbox":"lib/modules/contentbox/"` in its installPaths. Text replacement
	 * keeps the formatting of the file, which a JSON round trip would not.
	 */
	private function fixBoxJson( required path ){
		if ( !fileExists( arguments.path ) ) {
			return;
		}
		var text = fileRead( arguments.path );
		if ( text contains variables.WRONG_PATH ) {
			fileWrite(
				arguments.path,
				replace(
					text,
					variables.WRONG_PATH,
					variables.RIGHT_PATH,
					"all"
				)
			);
		}
	}

}
