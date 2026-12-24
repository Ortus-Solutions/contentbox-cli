<cfoutput>
<section id="body-main">
	<!--- ContentBoxEvent --->
	#cb.event( "cbui_preArchivesDisplay" )#

	<h1>Blog Archives - #prc.entriesCount# Record(s)</h1>

	<!--- Entries displayed here, the look of each one is templates/entry.cfm --->
	#cb.quickEntries()#

	<!--- ContentBoxEvent --->
	#cb.event( "cbui_postArchivesDisplay" )#
</section>
</cfoutput>
