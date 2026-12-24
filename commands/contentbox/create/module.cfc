/**
 * Create a new module in an existing ContentBox application. Run it in the root of your site, the module is
 * created in `modules_app/contentbox-custom/_modules`, where ContentBox loads custom modules from.
 * .
 * {code:bash}
 * contentbox create module myModule
 * {code}
 *
 **/
component {

	/**
	 * @name Name of the module to create.
	 * @author Whoever wrote this module
	 * @authorURL The author's URL
	 * @description The description for this module
	 * @version The semantic version number: major.minior.patch
	 * @cfmapping A CF app mapping to create that points to the root of this module
	 * @modelNamespace The namespace to use when mapping the models in this module
	 * @dependencies The list of dependencies for this module
	 * @directory The base directory to create the module in, it is created if it does not exist
	 * @script.hint Generate content in script markup or tag markup
	 **/
	function run(
		required name,
		author         = "",
		authorURL      = "",
		description    = "",
		version        = "1.0.0",
		cfmapping      = arguments.name,
		modelNamespace = arguments.name,
		dependencies   = "",
		directory      = scaffolder().getDefaultDirectory( "module" ),
		boolean script = true
	){
		arguments.directory = resolvePath( arguments.directory );

		try {
			var created = scaffolder().createModule( argumentCollection = arguments );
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
