/**
 * The fake shell a command runs against in a spec: it records every `command( "..." ).params( ... ).run()`
 * and answers `ask()`, `multiSelect().ask()` and `confirm()` from lists given up front.
 */
component {

	variables.commands = [];
	variables.questions = [];

	/**
	 * @asks     The answers for ask(), in the order the command asks them
	 * @selects  The answers for multiSelect().ask(), in order
	 * @confirms The answers for confirm(), in order
	 */
	function init(
		array asks     = [],
		array selects  = [],
		array confirms = [ true ]
	){
		variables.asks     = arguments.asks;
		variables.selects  = arguments.selects;
		variables.confirms = arguments.confirms;
		variables.print    = new "contentbox-cli.tests.resources.FluentPrint"();
		return this;
	}

	function getPrint(){
		return variables.print;
	}

	/**
	 * What `command( name )` returns in a command
	 */
	function command( required name ){
		return new "contentbox-cli.tests.resources.RecordedCommand"( arguments.name, this );
	}

	function record( required name, required struct params ){
		variables.commands.append( { name : arguments.name, params : arguments.params } );
	}

	array function getCommands(){
		return variables.commands;
	}

	/**
	 * The names of the commands that ran, in order
	 */
	array function getCommandNames(){
		return variables.commands.map( ( c ) => c.name );
	}

	/**
	 * The params of the first command with that name
	 */
	struct function getParams( required name ){
		for ( var c in variables.commands ) {
			if ( c.name == arguments.name ) {
				return c.params;
			}
		}
		throw( type = "NotFound", message = "The command [#arguments.name#] did not run" );
	}

	array function getQuestions(){
		return variables.questions;
	}

	function ask( required message ){
		variables.questions.append( arguments.message );
		return shift( variables.asks, "" );
	}

	function multiSelect(){
		return new "contentbox-cli.tests.resources.RecordedSelect"( this );
	}

	function nextSelect( required question ){
		variables.questions.append( arguments.question );
		return shift( variables.selects, "" );
	}

	boolean function confirm(){
		return shift( variables.confirms, false );
	}

	private function shift( required array list, required defaultValue ){
		if ( !arguments.list.len() ) {
			return arguments.defaultValue;
		}
		var value = arguments.list[ 1 ];
		arguments.list.deleteAt( 1 );
		return value;
	}

}
