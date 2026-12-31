component extends="testbox.system.BaseSpec" {

	function beforeAll(){
		variables.builder  = new "contentbox-cli.models.EnvironmentBuilder"();
		variables.template = fileRead( expandPath( "/contentbox-cli/templates/.env.template" ) );
	}

	function run(){
		describe( "EnvironmentBuilder", function(){
			it( "supports MySQL8, PostgreSQL, MicrosoftSQL, Oracle and SQLite only", function(){
				expect( builder.getDatabases().sort( "text" ) ).toBe( [
					"MicrosoftSQL",
					"MySQL8",
					"Oracle",
					"PostgreSQL",
					"SQLite"
				] );
				expect( builder.isValidDatabase( "mysql8" ) ).toBeTrue();
				expect( builder.isValidDatabase( "oracle" ) ).toBeTrue();
				expect( builder.isValidDatabase( "sqlite" ) ).toBeTrue();
				expect( builder.isValidDatabase( "HyperSonicSQL" ) ).toBeFalse();
				expect( builder.isValidDatabase( "MySQL5" ) ).toBeFalse();
			} );

			it( "validates BoxLang versions", function(){
				for (
					var v in [
						"1",
						"1.20",
						"1.20.1",
						"be",
						"boxlang@1",
						"1.21.0-snapshot"
					]
				) {
					expect( builder.isValidBoxLangVersion( v ) ).toBeTrue( v );
				}
				for (
					var v in [
						"",
						"lucee@5",
						"adobe@2023",
						"boxlang@",
						"1.x",
						"latest"
					]
				) {
					expect( builder.isValidBoxLangVersion( v ) ).toBeFalse( v );
				}
			} );

			it( "normalizes the engine id", function(){
				expect( builder.getEngineID( "1" ) ).toBe( "boxlang@1" );
				expect( builder.getEngineID( "boxlang@1.20.1" ) ).toBe( "boxlang@1.20.1" );
				expect( builder.getEngineID( "be" ) ).toBe( "boxlang@be" );
			} );

			it( "installs the right BoxLang modules per database", function(){
				expect( builder.getModuleInstallScript( "MySQL8" ) ).toBe(
					"install bx-orm@2,bx-compat-cfml,bx-mail,bx-pdf,bx-esapi,bx-password-encrypt@1.0.2,bx-image,bx-mysql --noSave"
				);
				expect( builder.getBoxLangModules( "PostgreSQL" ).last() ).toBe( "bx-postgresql" );
				expect( builder.getBoxLangModules( "MicrosoftSQL" ).last() ).toBe( "bx-mssql" );
				expect( builder.getBoxLangModules( "Oracle" ).last() ).toBe( "bx-oracle" );
				expect( builder.getBoxLangModules( "SQLite" ).last() ).toBe( "bx-sqlite" );
			} );

			it( "throws on an unsupported database", function(){
				expect( function(){
					builder.getProfile( "HyperSonicSQL" );
				} ).toThrow( "InvalidDatabase" );
			} );

			it( "knows which databases are file based", function(){
				expect( builder.isFileBased( "SQLite" ) ).toBeTrue();
				expect( builder.isFileBased( "MySQL8" ) ).toBeFalse();
				expect( builder.isFileBased( "Oracle" ) ).toBeFalse();
			} );

			it( "defaults the database name", function(){
				expect( builder.getDefaultDatabaseName( "MySQL8", "/sites/a" ) ).toBe( "contentbox" );
				expect( builder.getDefaultDatabaseName( "SQLite", "/sites/a/" ) ).toBe( "/sites/a/data/contentbox.sqlite" );
			} );

			describe( "build()", function(){
				it( "builds a MySQL 8 environment", function(){
					var env = build( "MySQL8" );
					expect( env ).toInclude( "APPNAME=MySite" );
					expect( env ).toInclude( "ENVIRONMENT=development" );
					expect( env ).toInclude( "COLDBOX_REINITPASSWORD=cbpass" );
					expect( env ).toInclude( "ORM_DIALECT=org.hibernate.dialect.MySQLDialect" );
					expect( env ).toInclude( "DB_DRIVER=MySQL" );
					expect( env ).toInclude( "DB_CLASS=com.mysql.cj.jdbc.Driver" );
					expect( env ).toInclude( "DB_PORT=3306" );
					expect( env ).toInclude( "DB_DATABASE=contentbox" );
					expect( env ).toInclude( "DB_USER=dbuser" );
					expect( env ).toInclude( "DB_CONNECTIONSTRING=jdbc:mysql://localhost:3306/contentbox?" );
				} );

				it( "builds a PostgreSQL environment", function(){
					var env = build( "PostgreSQL" );
					expect( env ).toInclude( "ORM_DIALECT=org.hibernate.dialect.PostgreSQLDialect" );
					expect( env ).toInclude( "DB_CLASS=org.postgresql.Driver" );
					expect( env ).toInclude( "DB_PORT=5432" );
					expect( env ).toInclude( "DB_SCHEMA=public" );
					expect( env ).toInclude( "DB_CONNECTIONSTRING=jdbc:postgresql://localhost:5432/contentbox" );
				} );

				it( "selects the lowercase migrations grammar for PostgreSQL", function(){
					var env = build( "PostgreSQL" );
					expect( env ).toInclude( "DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli" );
					// exactly one active DB_GRAMMAR line
					var active = listToArray( env, chr( 10 ) ).filter( ( line ) => reFind( "^DB_GRAMMAR=", line ) );
					expect( active ).toHaveLength( 1 );
				} );

				it( "replaces a DB_GRAMMAR line the template already has", function(){
					var env = builder.build(
						template        = "DB_DRIVER=x#chr( 10 )#DB_GRAMMAR=AutoDiscover@qb",
						name            = "MySite",
						coldboxPassword = "cbpass",
						databaseType    = "PostgreSQL"
					);
					expect( env ).toInclude( "DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli" );
					expect( env ).notToInclude( "AutoDiscover@qb" );
				} );

				it( "adds DB_GRAMMAR when the template only has it commented out", function(){
					var env = builder.build(
						template        = "DB_DRIVER=x#chr( 10 )###DB_GRAMMAR=",
						name            = "MySite",
						coldboxPassword = "cbpass",
						databaseType    = "PostgreSQL"
					);
					var active = listToArray( env, chr( 10 ) ).filter( ( line ) => reFind( "^DB_GRAMMAR=", line ) );
					expect( active ).toBe( [ "DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli" ] );
				} );

				it( "keeps the default grammar for the other databases", function(){
					for ( var db in [ "MySQL8", "MicrosoftSQL", "Oracle", "SQLite" ] ) {
						var active = listToArray( build( db ), chr( 10 ) ).filter( ( line ) => reFind(
							"^DB_GRAMMAR=.+",
							line
						) );
						expect( active ).toBeEmpty( db );
					}
				} );

				it( "tells PostgreSQL users about the grammar and nobody else", function(){
					expect( builder.getGrammarNotice( "PostgreSQL" ) ).toInclude(
						"DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli is set"
					);
					expect( builder.getGrammarNotice( "PostgreSQL", false ) ).toInclude( "will be set" );
					for ( var db in [ "MySQL8", "MicrosoftSQL", "Oracle", "SQLite" ] ) {
						expect( builder.getGrammarNotice( db ) ).toBe( "", db );
					}
				} );

				it( "builds an Oracle environment", function(){
					var env = build( "Oracle" );
					expect( env ).toInclude( "ORM_DIALECT=org.hibernate.dialect.OracleDialect" );
					expect( env ).toInclude( "DB_DRIVER=oracle" );
					expect( env ).toInclude( "DB_CLASS=oracle.jdbc.OracleDriver" );
					expect( env ).toInclude( "DB_PORT=1521" );
					expect( env ).toInclude( "DB_CONNECTIONSTRING=jdbc:oracle:thin:@//localhost:1521/contentbox" );
				} );

				it( "builds a SQLite environment", function(){
					var env = build(
						"SQLite",
						{
							databaseName     : "/sites/a/data/contentbox.sqlite",
							databaseUsername : "",
							databasePassword : ""
						}
					);
					expect( env ).toInclude( "ORM_DIALECT=org.hibernate.community.dialect.SQLiteDialect" );
					expect( env ).toInclude( "DB_DRIVER=sqlite" );
					expect( env ).toInclude( "DB_CLASS=org.sqlite.JDBC" );
					expect( env ).toInclude( "DB_DATABASE=/sites/a/data/contentbox.sqlite" );
					expect( env ).toInclude( "DB_CONNECTIONSTRING=jdbc:sqlite:/sites/a/data/contentbox.sqlite" );
				} );

				it( "builds a Microsoft SQL environment", function(){
					var env = build( "MicrosoftSQL" );
					expect( env ).toInclude( "ORM_DIALECT=org.hibernate.dialect.SQLServerDialect" );
					expect( env ).toInclude( "DB_CLASS=com.microsoft.sqlserver.jdbc.SQLServerDriver" );
					expect( env ).toInclude( "DB_PORT=1433" );
					expect( env ).toInclude( "jdbc:sqlserver://localhost:1433;DATABASENAME=contentbox;" );
				} );

				it( "uses a custom host, port and database name", function(){
					var env = build(
						"MySQL8",
						{
							databaseHost : "db.internal",
							databasePort : "3307",
							databaseName : "mysite"
						}
					);
					expect( env ).toInclude( "DB_HOST=db.internal" );
					expect( env ).toInclude( "DB_PORT=3307" );
					expect( env ).toInclude( "DB_DATABASE=mysite" );
					expect( env ).toInclude( "jdbc:mysql://db.internal:3307/mysite?" );
				} );

				it( "switches the environment to production", function(){
					expect( build( "MySQL8", { production : true } ) ).toInclude( "ENVIRONMENT=production" );
				} );

				it( "writes passwords with special characters literally", function(){
					var env = build(
						"MySQL8",
						{ databasePassword : "p$1\2&##x=y" }
					);
					expect( env ).toInclude( "DB_PASSWORD=p$1\2&##x=y" );
				} );

				it( "leaves comments and unrelated settings alone", function(){
					var env = build( "MySQL8" );
					expect( env ).toInclude( "ORM_LOGSQL=false" );
					expect( env ).toInclude( "S3_REGION=us-east-1" );
					expect( env ).toInclude( "## ContentBox ORM Settings" );
				} );

				it( "contains no Lucee or Adobe settings", function(){
					var env = lCase( build( "MySQL8" ) );
					expect( env ).notToInclude( "lucee" );
					expect( env ).notToInclude( "adobe" );
					expect( env ).notToInclude( "cfconfig_adminpassword" );
				} );
			} );
		} );
	}

	private function build( databaseType, overrides = {} ){
		var args = {
			template         : variables.template,
			name             : "MySite",
			coldboxPassword  : "cbpass",
			databaseType     : arguments.databaseType,
			databaseUsername : "dbuser",
			databasePassword : "dbpass"
		};
		structAppend( args, arguments.overrides, true );
		return variables.builder.build( argumentCollection = args );
	}

}
