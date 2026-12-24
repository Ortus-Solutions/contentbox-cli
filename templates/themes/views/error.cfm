<cfoutput>
<section id="body-main">
	<h1>Houston we have a problem!</h1>
	<p><strong>Fault Action:</strong> <code>#prc.faultAction#</code></p>

	<!--- Dev Debugging --->
	<cfif getSetting( "environment" ) eq "development">
		<pre>#encodeForHTML( prc.exception.message )# #encodeForHTML( prc.exception.detail )#</pre>
		<pre>#encodeForHTML( prc.exception.stackTrace )#</pre>
	</cfif>

	<p><a href="#cb.linkHome()#">Go Home</a></p>
</section>
</cfoutput>
