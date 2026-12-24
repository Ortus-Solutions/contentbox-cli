/**
 * Runs the TestBox specs in `tests/specs` inside CommandBox.
 *
 * Usage: box task run build/Tests.cfc
 */
component {

	/**
	 * Run my test suites
	 */
	function run(){
		var root = getCWD();

		if ( !directoryExists( root & "/testbox" ) ) {
			return error( "TestBox is not installed. Run `box install` first." );
		}

		// Map TestBox and this module so specs can find their classes
		variables.fileSystemUtil.createMapping( "/testbox", root & "/testbox" );
		variables.fileSystemUtil.createMapping( "/contentbox-cli", root );

		var testbox = new testbox.system.TestBox(
			directory = {
				mapping : "contentbox-cli.tests.specs",
				recurse : true
			}
		);
		print.line( testbox.run( reporter = "text" ) ).toConsole();

		var result = testbox.getResult();
		if ( result.getTotalFail() + result.getTotalError() > 0 ) {
			return error( "X Tests failed: #result.getTotalFail()# failures, #result.getTotalError()# errors" );
		}

		print.boldGreenLine( "√ All #result.getTotalPass()# specs passed" );
	}

}
