<cfoutput>
<footer id="footer">
	<p>Copyright &copy; #cb.siteName()#. All rights reserved.</p>
	<p>Powered by ContentBox v#cb.getContentBoxVersion()#</p>
	<!--- ContentBoxEvent --->
	#cb.event( "cbui_footer" )#
</footer>
</cfoutput>
