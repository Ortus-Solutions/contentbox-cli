component extends="testbox.system.BaseSpec" {

	function beforeAll(){
		variables.layout = new "contentbox-cli.models.InstallLayout"();
		variables.root   = getTempDirectory() & "contentbox-cli-layout-" & createUUID();
	}

	function afterAll(){
		if ( directoryExists( variables.root ) ) {
			directoryDelete( variables.root, true );
		}
	}

	function run(){
		describe( "InstallLayout", function(){
			beforeEach( function(){
				variables.site = variables.root & "/" & createUUID();
				directoryCreate( site, true );
			} );

			it( "moves ContentBox from lib/modules to modules", function(){
				directoryCreate( site & "/lib/modules/contentbox/migrations", true );
				fileWrite( site & "/lib/modules/contentbox/migrations/init.cfc", "init" );

				expect( layout.normalize( site ) ).toBeTrue();

				expect( directoryExists( site & "/lib/modules/contentbox" ) ).toBeFalse();
				expect( fileRead( site & "/modules/contentbox/migrations/init.cfc" ) ).toBe( "init" );
			} );

			it( "leaves the other modules in lib/modules alone", function(){
				directoryCreate( site & "/lib/modules/contentbox", true );
				directoryCreate( site & "/lib/modules/other", true );

				layout.normalize( site );

				expect( directoryExists( site & "/lib/modules/other" ) ).toBeTrue();
			} );

			it( "adds modules next to an existing folder", function(){
				directoryCreate( site & "/lib/modules/contentbox", true );
				directoryCreate( site & "/modules/contentbox-installer", true );

				expect( layout.normalize( site ) ).toBeTrue();

				expect( directoryExists( site & "/modules/contentbox-installer" ) ).toBeTrue();
				expect( directoryExists( site & "/modules/contentbox" ) ).toBeTrue();
			} );

			it( "points the box.json install path at modules and keeps its formatting", function(){
				directoryCreate( site & "/lib/modules/contentbox", true );
				var json = '{
    "installPaths":{
        "coldbox":"lib/coldbox/",
        "contentbox":"lib/modules/contentbox/"
    }
}';
				fileWrite( site & "/box.json", json );

				layout.normalize( site );

				expect( fileRead( site & "/box.json" ) ).toBe( replace( json, "lib/modules/contentbox/", "modules/contentbox/" ) );
			} );

			it( "does nothing when ContentBox is already in modules", function(){
				directoryCreate( site & "/modules/contentbox", true );
				fileWrite( site & "/modules/contentbox/ok.txt", "ok" );

				expect( layout.normalize( site ) ).toBeFalse();
				expect( fileExists( site & "/modules/contentbox/ok.txt" ) ).toBeTrue();
			} );

			it( "does nothing when both folders exist", function(){
				directoryCreate( site & "/lib/modules/contentbox", true );
				directoryCreate( site & "/modules/contentbox", true );

				expect( layout.normalize( site ) ).toBeFalse();
				expect( directoryExists( site & "/lib/modules/contentbox" ) ).toBeTrue();
			} );

			it( "does nothing in an empty site", function(){
				expect( layout.normalize( site & "/" ) ).toBeFalse();
				expect( directoryExists( site & "/modules" ) ).toBeFalse();
			} );
		} );
	}

}
