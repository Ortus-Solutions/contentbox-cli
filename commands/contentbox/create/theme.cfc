/**
 * Create a new theme in an existing ContentBox application. Run it in the root of your site, the theme is
 * created in `modules_app/contentbox-custom/_themes`, where ContentBox loads custom themes from.
 * .
 * {code:bash}
 * contentbox create theme myTheme
 * {code}
 *
 **/
component {

	/**
	 * @name The name of the theme, it is also the name of its folder
	 * @description What the theme looks like
	 * @version The semantic version number: major.minior.patch
	 * @author Whoever wrote this theme
	 * @authorURL The author's URL
	 * @directory The directory to create the theme in, it is created if it does not exist
	 **/
	function run(
		required name,
		description = "",
		version     = "1.0.0",
		author      = "",
		authorURL   = "",
		directory   = scaffolder().getDefaultDirectory( "theme" )
	){
		arguments.directory = resolvePath( arguments.directory );

		try {
			var created = scaffolder().createTheme( argumentCollection = arguments );
		} catch ( InvalidName e ) {
			return error( e.message );
		} catch ( TargetExists e ) {
			return error( e.message );
		}

		print.line();
		print.greenLine( "Created " & arguments.directory & "/#arguments.name#" );
		for ( var thing in created ) {
			print.greenLine( "Created " & thing );
		}
	}

	/**
	 * The scaffolder is fetched when it is needed, `property inject` is not populated on commands
	 */
	private function scaffolder(){
		return getInstance( "Scaffolder@contentbox-cli" );
	}

}
