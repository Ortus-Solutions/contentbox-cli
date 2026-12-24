/**
 * Create a new widget in an existing ContentBox application. Run it in the root of your site, the widget is
 * created in `modules_app/contentbox-custom/_widgets`, where ContentBox loads custom widgets from.
 * .
 * {code:bash}
 * contentbox create widget myWidget
 * {code}
 *
 **/
component {

	/**
	 * @name The name of the widget, it is also the name of the component
	 * @description What the widget does
	 * @version The semantic version number: major.minior.patch
	 * @author Whoever wrote this widget
	 * @authorURL The author's URL
	 * @icon The Font Awesome icon name shown in the admin
	 * @directory The directory to create the widget in, it is created if it does not exist
	 **/
	function run(
		required name,
		description = "",
		version     = "1.0.0",
		author      = "",
		authorURL   = "",
		icon        = "info",
		directory   = scaffolder().getDefaultDirectory( "widget" )
	){
		arguments.directory = resolvePath( arguments.directory );

		try {
			var created = scaffolder().createWidget( argumentCollection = arguments );
		} catch ( InvalidName e ) {
			return error( e.message );
		} catch ( TargetExists e ) {
			return error( e.message );
		}

		print.line();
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
