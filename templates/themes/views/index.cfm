<cfoutput>
<section id="body-main">
	<h1>Blog</h1>

	<!--- ContentBoxEvent --->
	#cb.event( "cbui_preIndexDisplay" )#

	<!--- Are we filtering by category? --->
	<cfif len( rc.category )>
		<p>
			Category Filtering: '#encodeForHTML( rc.category )#'
			<a href="#cb.linkBlog()#" title="Remove filter and view all entries">Remove Filter</a>
		</p>
	</cfif>

	<!--- Are we searching --->
	<cfif len( rc.q )>
		<p>
			Searching by: '#encodeForHTML( rc.q )#'
			<a href="#cb.linkBlog()#" title="Clear search and view all entries">Clear Search</a>
		</p>
	</cfif>

	<!--- Entries displayed here, the look of each one is templates/entry.cfm --->
	#cb.quickEntries()#

	<!--- Pagination --->
	<cfif prc.entriesCount>
		#cb.quickPaging()#
	</cfif>

	<!--- ContentBoxEvent --->
	#cb.event( "cbui_postIndexDisplay" )#
</section>
</cfoutput>
