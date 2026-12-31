/**
 * Builds the `.env` contents and the BoxLang server settings for a ContentBox installation.
 *
 * This is pure logic with no CommandBox dependencies so it can be unit tested.
 * ContentBox runs on BoxLang with the bx-orm module only.
 */
component singleton {

	/**
	 * The supported databases and how to connect to them from BoxLang.
	 *
	 * - driver: the ContentBox DB_DRIVER value
	 * - class: the JDBC driver class provided by the BoxLang module
	 * - dialect: a Hibernate 7 dialect for bx-orm
	 * - module: the BoxLang module that ships the JDBC driver
	 * - grammar: the qb grammar ContentBox migrations must use, empty to keep the default (AutoDiscover@qb)
	 */
	variables.databases = {
		"MySQL8" : {
			display       : "MySQL 8+",
			driver        : "MySQL",
			class         : "com.mysql.cj.jdbc.Driver",
			port          : 3306,
			dialect       : "org.hibernate.dialect.MySQLDialect",
			module        : "bx-mysql",
			bundleName    : "com.mysql.cj",
			bundleVersion : "8.0.24",
			schema        : "",
			fileBased     : false,
			connection    : "jdbc:mysql://{host}:{port}/{database}?allowPublicKeyRetrieval=true&useSSL=false&useUnicode=true&characterEncoding=UTF-8&serverTimezone=UTC"
		},
		"PostgreSQL" : {
			display       : "PostgreSQL",
			driver        : "PostgreSQL",
			class         : "org.postgresql.Driver",
			port          : 5432,
			dialect       : "org.hibernate.dialect.PostgreSQLDialect",
			module        : "bx-postgresql",
			bundleName    : "org.postgresql.jdbc",
			bundleVersion : "42.7.4",
			schema        : "public",
			// qb quotes every identifier it creates, and PostgreSQL folds unquoted names to lowercase, which
			// is how the ContentBox ORM and HQL reference them. This grammar creates everything lowercase.
			grammar       : "PostgresLowercaseGrammar@contentbox-cli",
			fileBased     : false,
			connection    : "jdbc:postgresql://{host}:{port}/{database}"
		},
		"MicrosoftSQL" : {
			display       : "Microsoft SQL Server",
			driver        : "mssql",
			class         : "com.microsoft.sqlserver.jdbc.SQLServerDriver",
			port          : 1433,
			dialect       : "org.hibernate.dialect.SQLServerDialect",
			module        : "bx-mssql",
			bundleName    : "mssqljdbc4",
			bundleVersion : "12.4.2.jre11",
			schema        : "",
			fileBased     : false,
			connection    : "jdbc:sqlserver://{host}:{port};DATABASENAME={database};sendStringParametersAsUnicode=true;SelectMethod=direct;encrypt=true;trustServerCertificate=true"
		},
		"Oracle" : {
			display       : "Oracle",
			driver        : "oracle",
			class         : "oracle.jdbc.OracleDriver",
			port          : 1521,
			dialect       : "org.hibernate.dialect.OracleDialect",
			module        : "bx-oracle",
			bundleName    : "",
			bundleVersion : "",
			schema        : "",
			fileBased     : false,
			connection    : "jdbc:oracle:thin:@//{host}:{port}/{database}"
		},
		"SQLite" : {
			display       : "SQLite",
			driver        : "sqlite",
			class         : "org.sqlite.JDBC",
			port          : "",
			dialect       : "org.hibernate.community.dialect.SQLiteDialect",
			module        : "bx-sqlite",
			bundleName    : "",
			bundleVersion : "",
			schema        : "",
			fileBased     : true,
			connection    : "jdbc:sqlite:{database}"
		}
	};

	/**
	 * BoxLang modules every ContentBox server needs, besides the database driver module
	 */
	variables.baseModules = [
		"bx-orm@2",
		"bx-compat-cfml",
		"bx-mail",
		"bx-pdf",
		"bx-esapi",
		"bx-password-encrypt@1.0.2",
		"bx-image"
	];

	/**
	 * The supported database type names
	 */
	array function getDatabases(){
		return variables.databases.keyArray();
	}

	/**
	 * Is this a supported database type? Case insensitive.
	 */
	boolean function isValidDatabase( required databaseType ){
		return arrayFindNoCase(
			getDatabases(),
			arguments.databaseType
		) > 0;
	}

	/**
	 * Is this a valid BoxLang version? Examples: 1, 1.20, 1.20.1, be, 1.21.0-snapshot.
	 * An optional `boxlang@` prefix is accepted.
	 */
	boolean function isValidBoxLangVersion( required boxlangVersion ){
		return reFind(
			"^(boxlang@)?(be|\d+(\.\d+){0,2}(-snapshot)?)$",
			trim( arguments.boxlangVersion )
		) > 0;
	}

	/**
	 * Normalizes a BoxLang version to the CommandBox engine id: `boxlang@1`, `boxlang@be`, ...
	 */
	string function getEngineID( required boxlangVersion ){
		var version = trim( arguments.boxlangVersion );
		return "boxlang@" & reReplaceNoCase( version, "^boxlang@", "" );
	}

	/**
	 * Get the profile of a database type
	 *
	 * @throws InvalidDatabase
	 */
	struct function getProfile( required databaseType ){
		for ( var name in variables.databases ) {
			if ( name == arguments.databaseType ) {
				return variables.databases[ name ];
			}
		}
		// try case insensitive
		for ( var name in variables.databases ) {
			if ( compareNoCase( name, arguments.databaseType ) == 0 ) {
				return variables.databases[ name ];
			}
		}
		throw(
			type    = "InvalidDatabase",
			message = "The database passed (#arguments.databaseType#) is not valid. Valid choices are #getDatabases().toList( ", " )#"
		);
	}

	/**
	 * Is this a file based database like SQLite? Those have no host, port or credentials,
	 * the database name is the path of the database file.
	 */
	boolean function isFileBased( required databaseType ){
		return getProfile( arguments.databaseType ).fileBased;
	}

	/**
	 * The default database name: `contentbox` for server databases, or the path of the
	 * database file inside the installation for file based ones.
	 *
	 * @installDir The directory ContentBox is installed in
	 */
	string function getDefaultDatabaseName(
		required databaseType,
		required installDir
	){
		if ( !isFileBased( arguments.databaseType ) ) {
			return "contentbox";
		}
		return reReplace( arguments.installDir, "[/\\]+$", "" ) & "/data/contentbox.sqlite";
	}

	/**
	 * The BoxLang modules a server for this database needs, as an array
	 */
	array function getBoxLangModules( required databaseType ){
		var modules = duplicate( variables.baseModules );
		modules.append( getProfile( arguments.databaseType ).module );
		return modules;
	}

	/**
	 * The CommandBox command to install the BoxLang modules when the server is first installed
	 */
	string function getModuleInstallScript( required databaseType ){
		return "install #getBoxLangModules( arguments.databaseType ).toList( "," )# --noSave";
	}

	/**
	 * A short notice for databases that need a specific migrations grammar, empty for the others.
	 *
	 * @databaseType The database type
	 * @written True once the .env is written ("is set"), false before it is ("will be set")
	 */
	string function getGrammarNotice(
		required databaseType,
		boolean written = true
	){
		var profile = getProfile( arguments.databaseType );
		if ( !profile.keyExists( "grammar" ) || !len( profile.grammar ) ) {
			return "";
		}
		return "#profile.display#: DB_GRAMMAR=#profile.grammar# #arguments.written ? "is" : "will be"# set in the .env so the migrations create lowercase table and column names. Keep it set for the life of the database.";
	}

	/**
	 * Builds the `.env` contents out of the template.
	 *
	 * @template The contents of the .env template
	 * @name The site name
	 * @production Production or development
	 * @coldboxPassword The ColdBox reinit password
	 * @databaseType The database type
	 * @databaseHost The database host
	 * @databasePort The database port or empty for the default of the database type
	 * @databaseName The database name
	 * @databaseUsername The database username
	 * @databasePassword The database password
	 * @jwtSecret The JWT secret
	 */
	string function build(
		required template,
		required name,
		boolean production = false,
		required coldboxPassword,
		required databaseType,
		databaseHost     = "localhost",
		databasePort     = "",
		databaseName     = "contentbox",
		databaseUsername = "",
		databasePassword = "",
		jwtSecret        = ""
	){
		var profile = getProfile( arguments.databaseType );
		var port    = len( arguments.databasePort ) ? arguments.databasePort : profile.port;
		var connect = profile.connection
			.replace(
				"{host}",
				arguments.databaseHost,
				"all"
			)
			.replace( "{port}", port, "all" )
			.replace(
				"{database}",
				arguments.databaseName,
				"all"
			);

		var values = {
			"APPNAME"                : arguments.name,
			"ENVIRONMENT"            : arguments.production ? "production" : "development",
			"COLDBOX_REINITPASSWORD" : arguments.coldboxPassword,
			"ORM_DIALECT"            : profile.dialect,
			"DB_DRIVER"              : profile.driver,
			"DB_CLASS"               : profile.class,
			"DB_BUNDLEVERSION"       : profile.bundleVersion,
			"DB_BUNDLENAME"          : profile.bundleName,
			"DB_HOST"                : arguments.databaseHost,
			"DB_PORT"                : port,
			"DB_CONNECTIONSTRING"    : connect,
			"DB_SCHEMA"              : profile.schema,
			"DB_DATABASE"            : arguments.databaseName,
			"DB_USER"                : arguments.databaseUsername,
			"DB_PASSWORD"            : arguments.databasePassword,
			"JWT_SECRET"             : arguments.jwtSecret
		};

		// Only databases that need a specific migrations grammar get one, the others keep the default
		var grammar = profile.keyExists( "grammar" ) ? profile.grammar : "";
		if ( len( grammar ) ) {
			values[ "DB_GRAMMAR" ] = grammar;
		}
		var grammarWritten = false;

		// Replace line by line so values are never interpreted as patterns
		var lines = listToArray( arguments.template, chr( 10 ), true );
		for ( var i = 1; i <= lines.len(); i++ ) {
			var line = lines[ i ];
			// Skip comments
			if ( left( lTrim( line ), 1 ) == "##" ) {
				continue;
			}
			var eqPos = find( "=", line );
			if ( eqPos == 0 ) {
				continue;
			}
			var key = trim( left( line, eqPos - 1 ) );
			if ( values.keyExists( key ) ) {
				lines[ i ] = key & "=" & values[ key ];
				if ( key == "DB_GRAMMAR" ) {
					grammarWritten = true;
				}
			}
		}

		// The template may not know about DB_GRAMMAR (or only have it commented out), so add it
		if ( len( grammar ) && !grammarWritten ) {
			lines.append( "" );
			lines.append( "## The qb grammar ContentBox migrations use. Keep it set for the life of the database" );
			lines.append( "DB_GRAMMAR=" & grammar );
		}

		return lines.toList( chr( 10 ) );
	}

}
