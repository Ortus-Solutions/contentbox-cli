/**
 * @description@
 */
component extends="contentbox.models.ui.BaseWidget" singleton {

	function init(){
		// Widget Properties
		setName( "@name@" );
		setVersion( "@version@" );
		setDescription( "@description@" );
		setAuthor( "@author@" );
		setAuthorURL( "@authorURL@" );
		setIcon( "@icon@" );

		return this;
	}

	/**
	 * Renders the widget
	 *
	 * @titleLevel The H{level} to use for the title, by default we use H2
	 */
	any function renderIt( string titleLevel = "2" ){
		var rString = "";

		saveContent variable="rString" {
			writeOutput( "<h#arguments.titleLevel#>@name@</h#arguments.titleLevel#>" );
		}

		return rString;
	}

}
