/**
 * Stands in for the `multiSelect()` question builder of CommandBox
 */
component {

	function init( required recorder ){
		variables.recorder = arguments.recorder;
		variables.question = "";
		return this;
	}

	function setQuestion( required question ){
		variables.question = arguments.question;
		return this;
	}

	function setOptions( required options ){
		return this;
	}

	function ask(){
		return variables.recorder.nextSelect( variables.question );
	}

}
