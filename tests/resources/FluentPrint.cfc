/**
 * Stands in for CommandBox's `print` helper. Every method call is recorded and returns the helper, so the
 * fluent chains the commands use (`print.blueLine( "x" ).line().toConsole()`) work.
 */
component {

	variables.calls = [];

	function onMissingMethod( required missingMethodName, required missingMethodArguments ){
		variables.calls.append( {
			method    : arguments.missingMethodName,
			arguments : arguments.missingMethodArguments
		} );
		return this;
	}

	array function getCalls(){
		return variables.calls;
	}

	/**
	 * Every text passed to a print call, in order
	 */
	array function getTexts(){
		return variables.calls.reduce( ( texts, call ) => {
			for ( var key in call.arguments ) {
				if ( isSimpleValue( call.arguments[ key ] ) && len( call.arguments[ key ] ) ) {
					texts.append( call.arguments[ key ] );
					break;
				}
			}
			return texts;
		}, [] );
	}

	boolean function printed( required text ){
		return getTexts().some( ( line ) => findNoCase( text, line ) > 0 );
	}

}
