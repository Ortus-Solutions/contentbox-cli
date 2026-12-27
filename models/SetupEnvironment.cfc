/**
 * The ContentBox first-start setup options, as `.env` values.
 *
 * ContentBox 7 has no web installer. It sets itself up on its first start from the CONTENTBOX_* environment
 * variables, and `contentbox setup` provides them. This is pure logic with no CommandBox dependencies so it can
 * be unit tested.
 */
component singleton {

	/**
	 * Option name => environment variable. Required options have no default.
	 */
	variables.options = [
		{ name : "adminUsername", env : "CONTENTBOX_ADMIN_USERNAME", required : true },
		{ name : "adminEmail", env : "CONTENTBOX_ADMIN_EMAIL", required : true },
		{ name : "adminPassword", env : "CONTENTBOX_ADMIN_PASSWORD", required : true, secret : true },
		{ name : "adminFirstName", env : "CONTENTBOX_ADMIN_FIRSTNAME" },
		{ name : "adminLastName", env : "CONTENTBOX_ADMIN_LASTNAME" },
		{ name : "siteName", env : "CONTENTBOX_SITE_NAME" },
		{ name : "siteTagLine", env : "CONTENTBOX_SITE_TAGLINE" },
		{ name : "siteDomain", env : "CONTENTBOX_SITE_DOMAIN" },
		{ name : "siteEmail", env : "CONTENTBOX_SITE_EMAIL" }
	];

	variables.minPasswordLength = 8;

	/**
	 * Does a password meet the password rules of ContentBox?
	 */
	boolean function isStrongPassword( required string password ){
		return len( arguments.password ) >= variables.minPasswordLength
		&& reFind( "[0-9]", arguments.password )
		&& reFind( "[A-Z]", arguments.password )
		&& reFind( "[a-z]", arguments.password )
		&& reFind( "[^0-9A-Za-z]", arguments.password );
	}

	/**
	 * The environment variables that hold a secret. They are removed from the .env once setup is done.
	 */
	array function getSecretVariables(){
		return variables.options.filter( ( o ) => o.keyExists( "secret" ) ).map( ( o ) => o.env );
	}

	/**
	 * The setup values, as environment variable => value, from the options that were passed. Options that
	 * are empty are left out so ContentBox uses its defaults.
	 *
	 * @options A struct of option name to value
	 *
	 * @throws SetupEnvironment.InvalidOptions when a required option is missing or the email is not valid
	 */
	struct function toVariables( required struct options ){
		var errors  = [];
		var results = {};

		variables.options.each( ( o ) => {
			var value = options.keyExists( o.name ) ? options[ o.name ] : "";
			// A password is kept exactly as typed, a space at either end is part of it
			if ( !o.keyExists( "secret" ) ) {
				value = trim( value );
			}
			if ( len( value ) ) {
				results[ o.env ] = value;
			} else if ( o.keyExists( "required" ) ) {
				errors.append( "#o.name# is required" );
			}
		} );

		if ( results.keyExists( "CONTENTBOX_ADMIN_EMAIL" ) && !isValid( "email", results.CONTENTBOX_ADMIN_EMAIL ) ) {
			errors.append( "adminEmail is not a valid email address" );
		}
		// The same rules as ContentBox itself, so a weak password fails here and not after the server waited for the first start
		if ( results.keyExists( "CONTENTBOX_ADMIN_PASSWORD" ) && !isStrongPassword( results.CONTENTBOX_ADMIN_PASSWORD ) ) {
			errors.append(
				"adminPassword must be at least #variables.minPasswordLength# characters with a digit, an uppercase letter, a lowercase letter and a special character"
			);
		}
		// A value with a line break would write extra lines into the .env
		results.each( ( k, v ) => {
			if ( reFind( "[\r\n]", v ) ) {
				errors.append( "#k# cannot contain a line break" );
			}
		} );

		if ( errors.len() ) {
			throw( type = "SetupEnvironment.InvalidOptions", message = errors.toList( "; " ) );
		}
		return results;
	}

	/**
	 * Put the values in the contents of a .env: a key that is there is replaced, a new one is added at the end.
	 *
	 * @env    The contents of the .env
	 * @values Environment variable => value
	 */
	string function apply( required string env, required struct values ){
		var lines = listToArray( arguments.env, chr( 10 ), true );
		var found = {};

		for ( var i = 1; i <= lines.len(); i++ ) {
			var key = lineKey( lines[ i ] );
			if ( len( key ) && arguments.values.keyExists( key ) ) {
				lines[ i ] = key & "=" & arguments.values[ key ];
				found[ key ] = true;
			}
		}
		// Add what is new, before the trailing empty line
		var added = arguments.values.keyArray().filter( ( k ) => !found.keyExists( k ) );
		if ( added.len() ) {
			if ( lines.len() && !len( lines.last() ) ) {
				lines.deleteAt( lines.len() );
			}
			if ( lines.len() ) {
				lines.append( "" );
			}
			lines.append( "## First start setup, written by `contentbox setup`. The secrets are removed once ContentBox is set up." );
			added.sort( "text" ).each( ( k ) => lines.append( k & "=" & values[ k ] ) );
			lines.append( "" );
		}
		return lines.toList( chr( 10 ) );
	}

	/**
	 * Blank the secret values of a .env, so a password does not stay on disk once ContentBox is set up
	 */
	string function removeSecrets( required string env ){
		var secrets = getSecretVariables();
		var lines   = listToArray( arguments.env, chr( 10 ), true );
		for ( var i = 1; i <= lines.len(); i++ ) {
			var key = lineKey( lines[ i ] );
			if ( len( key ) && secrets.findNoCase( key ) ) {
				lines[ i ] = key & "=";
			}
		}
		return lines.toList( chr( 10 ) );
	}

	/**
	 * The key of a KEY=value line, empty for comments and anything else
	 */
	private string function lineKey( required string line ){
		if ( left( lTrim( arguments.line ), 1 ) == "##" ) {
			return "";
		}
		var pos = find( "=", arguments.line );
		return pos ? trim( left( arguments.line, pos - 1 ) ) : "";
	}

}
