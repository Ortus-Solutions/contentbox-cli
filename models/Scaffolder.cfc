/**
 * Generates the files behind `contentbox create module|widget|theme`.
 *
 * The commands only parse arguments and print. The work is here so it can be unit tested against a real
 * temporary folder, without a CommandBox shell.
 *
 * Everything is created under the custom module of a ContentBox site, `modules_app/contentbox-custom`:
 * _modules, _themes and _widgets.
 */
component singleton {

	// Where ContentBox looks for custom assets, relative to the root of the site
	variables.DEFAULT_DIRECTORIES = {
		"module" : "modules_app/contentbox-custom/_modules",
		"theme"  : "modules_app/contentbox-custom/_themes",
		"widget" : "modules_app/contentbox-custom/_widgets"
	};

	// Widgets are components, themes and modules are folders: no dots, spaces or slashes
	variables.NAME_PATTERN = "^[A-Za-z][A-Za-z0-9_-]*$";

	/**
	 * The folder that holds the templates shipped with this CLI
	 */
	function getTemplatesPath(){
		return getCanonicalPath( getDirectoryFromPath( getCurrentTemplatePath() ) & "../templates" );
	}

	/**
	 * Where a type of asset is created when no directory is given, relative to the root of the site
	 *
	 * @type module, theme or widget
	 */
	function getDefaultDirectory( required type ){
		if ( !variables.DEFAULT_DIRECTORIES.keyExists( arguments.type ) ) {
			throw(
				type    = "InvalidType",
				message = "Unknown type [#arguments.type#]. Use module, theme or widget."
			);
		}
		return variables.DEFAULT_DIRECTORIES[ arguments.type ];
	}

	/**
	 * Throws InvalidName when the name cannot be used as a folder or component name
	 *
	 * @name The name to check
	 */
	function validateName( required name ){
		if (
			!reFind(
				variables.NAME_PATTERN,
				arguments.name
			)
		) {
			throw(
				type    = "InvalidName",
				message = "[#arguments.name#] is not a valid name. Start with a letter and use only letters, numbers, underscores and dashes."
			);
		}
		return this;
	}

	/**
	 * Replaces every @token@ in the text, ignoring case
	 *
	 * @text   The text with @tokens@
	 * @tokens A struct of token name to value
	 */
	function replaceTokens(
		required text,
		required struct tokens
	){
		for ( var token in arguments.tokens ) {
			arguments.text = replaceNoCase(
				arguments.text,
				"@#token#@",
				arguments.tokens[ token ],
				"all"
			);
		}
		return arguments.text;
	}

	/**
	 * Creates a widget component, `<directory>/<name>.cfc`
	 *
	 * @name        The widget name, it is also the component name
	 * @directory   The absolute folder to create it in, created if missing
	 * @description What the widget does
	 * @version     Semantic version
	 * @author      The author
	 * @authorURL   The author's URL
	 * @icon        The Font Awesome icon name shown in the admin
	 *
	 * @return The array of files created
	 */
	function createWidget(
		required name,
		required directory,
		description = "",
		version     = "1.0.0",
		author      = "",
		authorURL   = "",
		icon        = "info"
	){
		validateName( arguments.name );
		arguments.directory = trimTrailingSlash( arguments.directory );
		var target          = arguments.directory & "/" & arguments.name & ".cfc";
		if ( fileExists( target ) ) {
			throw(
				type    = "TargetExists",
				message = "The widget already exists: #target#"
			);
		}
		ensureDirectory( arguments.directory );

		fileWrite(
			target,
			replaceTokens(
				fileRead( getTemplatesPath() & "/widgets/Widget.cfc" ),
				{
					name        : arguments.name,
					description : arguments.description,
					version     : arguments.version,
					author      : arguments.author,
					authorURL   : arguments.authorURL,
					icon        : arguments.icon
				}
			)
		);
		return [ target ];
	}

	/**
	 * Creates a theme folder, `<directory>/<name>/`, with the descriptor, the layouts, views and templates
	 * ContentBox requires.
	 *
	 * @name        The theme name, it is also the folder name
	 * @directory   The absolute folder to create it in, created if missing
	 * @description What the theme looks like
	 * @version     Semantic version
	 * @author      The author
	 * @authorURL   The author's URL
	 *
	 * @return The array of files created
	 */
	function createTheme(
		required name,
		required directory,
		description = "",
		version     = "1.0.0",
		author      = "",
		authorURL   = ""
	){
		validateName( arguments.name );
		arguments.directory = trimTrailingSlash( arguments.directory );
		var target          = arguments.directory & "/" & arguments.name;
		if ( directoryExists( target ) ) {
			throw(
				type    = "TargetExists",
				message = "The theme already exists: #target#"
			);
		}
		ensureDirectory( arguments.directory );

		directoryCopy(
			getTemplatesPath() & "/themes",
			target,
			true
		);

		var tokens = {
			name        : arguments.name,
			description : arguments.description,
			version     : arguments.version,
			author      : arguments.author,
			authorURL   : arguments.authorURL
		};
		var files = directoryList( target, true, "path" );
		for ( var file in files ) {
			if ( fileExists( file ) ) {
				fileWrite(
					file,
					replaceTokens( fileRead( file ), tokens )
				);
			}
		}
		return files.filter( ( file ) => fileExists( file ) );
	}

	/**
	 * Creates a module folder, `<directory>/<name>/`, from the module templates
	 *
	 * @name           The module name
	 * @directory      The absolute folder to create it in, created if missing
	 * @author         The author
	 * @authorURL      The author's URL
	 * @description    What the module does
	 * @version        Semantic version
	 * @cfmapping      The CF mapping that points to the root of the module
	 * @modelNamespace The namespace to map the models of the module with
	 * @dependencies   A list of module dependencies
	 * @script         Script or tag markup for the generated handler
	 *
	 * @return The array of files and folders created
	 */
	function createModule(
		required name,
		required directory,
		author         = "",
		authorURL      = "",
		description    = "",
		version        = "1.0.0",
		cfmapping      = arguments.name,
		modelNamespace = arguments.name,
		dependencies   = "",
		boolean script = true
	){
		validateName( arguments.name );
		arguments.directory = trimTrailingSlash( arguments.directory );
		var target          = arguments.directory & "/" & arguments.name;
		if ( directoryExists( target ) ) {
			throw(
				type    = "TargetExists",
				message = "The module already exists: #target#"
			);
		}
		ensureDirectory( arguments.directory );

		var templates = getTemplatesPath() & "/modules";
		var config    = replaceTokens(
			fileRead( templates & "/ModuleConfig" & ( arguments.script ? "Script" : "" ) & ".cfc" ),
			{
				title          : arguments.name,
				author         : arguments.author,
				authorURL      : arguments.authorURL,
				description    : arguments.description,
				version        : arguments.version,
				cfmapping      : arguments.cfmapping,
				modelNamespace : arguments.modelNamespace,
				dependencies   : serializeJSON( listToArray( arguments.dependencies ) )
			}
		);

		directoryCopy( templates, target, true );

		// Keep the script or the tag flavor of the handler and the config
		if ( arguments.script ) {
			fileDelete( target & "/handlers/Home.cfc" );
			fileMove(
				target & "/handlers/HomeScript.cfc",
				target & "/handlers/Home.cfc"
			);
		} else {
			fileDelete( target & "/handlers/HomeScript.cfc" );
		}
		fileDelete( target & "/ModuleConfigScript.cfc" );
		fileWrite( target & "/ModuleConfig.cfc", config );

		return directoryList( target, true, "path" );
	}

	/**
	 * resolvePath() answers with a trailing slash
	 */
	private function trimTrailingSlash( required path ){
		return reReplace( arguments.path, "[/\\]+$", "" );
	}

	/**
	 * Creates the folder when it is missing
	 */
	private function ensureDirectory( required directory ){
		if ( !directoryExists( arguments.directory ) ) {
			directoryCreate( arguments.directory, true );
		}
	}

}
