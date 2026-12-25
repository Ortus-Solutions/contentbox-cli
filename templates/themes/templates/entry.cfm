<cfoutput>
<div class="post" id="post_#entry.getContentID()#">
	<h2>
		<a href="#cb.linkEntry( entry )#" rel="bookmark" title="#entry.getTitle()#">#entry.getTitle()#</a>
	</h2>
	<p>
		Posted by #entry.getAuthorName()# on #entry.getDisplayPublishedDate()#
		| <a href="#cb.linkEntry( entry )###comments" title="View Comments">#entry.getNumberOfApprovedComments()# Comments</a>
	</p>

	<!--- excerpt or content --->
	<cfif entry.hasExcerpt()>
		#entry.renderExcerpt()#
		<p><a href="#cb.linkEntry( entry )#" title="Read The Full Entry!">Read More...</a></p>
	<cfelse>
		#entry.renderContent()#
	</cfif>
</div>
</cfoutput>
