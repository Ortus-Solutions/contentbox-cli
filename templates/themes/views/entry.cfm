<cfoutput>
<section id="body-main">
	<!--- ContentBoxEvent --->
	#cb.event( "cbui_preEntryDisplay" )#

	<h1>#prc.entry.getTitle()#</h1>
	<p>
		Posted by #prc.entry.getAuthorName()# on #prc.entry.getDisplayPublishedDate()#
		| Categories: #cb.quickCategoryLinks( prc.entry )#
	</p>

	<!--- Render Content --->
	#prc.entry.renderContent()#

	<!--- Comments --->
	<section id="comments">
		<cfif cb.isCommentsEnabled( prc.entry )>
			#cb.quickCommentForm( prc.entry )#
		<cfelse>
			<p>Comments are currently closed</p>
		</cfif>
		#cb.quickComments()#
	</section>

	<!--- ContentBoxEvent --->
	#cb.event( "cbui_postEntryDisplay" )#
</section>
</cfoutput>
