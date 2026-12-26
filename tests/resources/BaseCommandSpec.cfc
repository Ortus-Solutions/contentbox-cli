/**
 * Base for specs of CommandBox commands. It builds the command with MockBox and puts the shell helpers a
 * command expects (getCWD, command, error, ask, multiSelect, confirm, getInstance, print) in front of a
 * CommandRecorder, so a command runs from start to end without a CommandBox shell.
 *
 * `error()` throws a CommandError, like the real one stops the command.
 */
component extends="testbox.system.BaseSpec" {

	/**
	 * @path     The dotted path of the command
	 * @cwd      The folder the command runs in, `getCWD()`
	 * @recorder The CommandRecorder to run against
	 */
	private function buildCommand(
		required path,
		required cwd,
		required recorder
	){
		var cmd      = createMock( arguments.path );
		var recorder = arguments.recorder;
		var models   = {
			"Banner@contentbox-cli"             : new "contentbox-cli.models.Banner"(),
			"EnvironmentBuilder@contentbox-cli" : new "contentbox-cli.models.EnvironmentBuilder"(),
			"InstallLayout@contentbox-cli"      : new "contentbox-cli.models.InstallLayout"(),
			"SetupEnvironment@contentbox-cli"   : new "contentbox-cli.models.SetupEnvironment"()
		};
		var settings = { templatesPath : expandPath( "/contentbox-cli/templates" ) };

		cmd.$( "getCWD", arguments.cwd );
		// Do not wait for a server to start: setup polls the site, a stub is harmless elsewhere
		cmd.$( "waitForSite", true );
		cmd.$( "resolveSiteUrl", "http://127.0.0.1:8080" );
		cmd.$( "command" ).$callback( function( required name ){
			return recorder.command( arguments.name );
		} );
		cmd.$( "error" ).$callback( function( required message ){
			throw( type = "CommandError", message = arguments.message );
		} );
		cmd.$( "ask" ).$callback( function( required message, mask = "" ){
			return recorder.ask( arguments.message );
		} );
		cmd.$( "multiSelect" ).$callback( function(){
			return recorder.multiSelect();
		} );
		cmd.$( "confirm" ).$callback( function( required message ){
			return recorder.confirm();
		} );
		cmd.$( "getInstance" ).$callback( function( id = "", dsl = "" ){
			return len( arguments.dsl ) ? settings : models[ arguments.id ];
		} );
		cmd.$property(
			propertyName  = "print",
			propertyScope = "variables",
			mock          = recorder.getPrint()
		);
		return cmd;
	}

	/**
	 * A new empty folder to run a command in
	 */
	private function newSite( required root ){
		var site = arguments.root & "/" & createUUID();
		directoryCreate( site, true );
		return site;
	}

}
