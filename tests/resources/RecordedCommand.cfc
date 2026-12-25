/**
 * What `command( "install" ).params( id = "x" ).run()` returns in a spec. Nothing runs, the recorder keeps it.
 */
component {

	function init( required name, required recorder ){
		variables.name     = arguments.name;
		variables.recorder = arguments.recorder;
		variables.params   = {};
		return this;
	}

	function params(){
		variables.params = duplicate( arguments );
		return this;
	}

	function run(){
		variables.recorder.record( variables.name, variables.params );
		return this;
	}

}
