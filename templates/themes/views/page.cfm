<cfoutput>
<!--- ContentBoxEvent --->
#cb.event( "cbui_prePageDisplay" )#

<section id="body-main">
	<h1>#prc.page.getTitle()#</h1>

	<!--- Render Content --->
	#prc.page.renderContent()#

	<!--- Comments --->
	<cfif cb.isCommentsEnabled( prc.page )>
		<section id="comments">
			#cb.quickCommentForm( prc.page )#
			#cb.quickComments()#
		</section>
	</cfif>
</section>

<!--- ContentBoxEvent --->
#cb.event( "cbui_postPageDisplay" )#
</cfoutput>
