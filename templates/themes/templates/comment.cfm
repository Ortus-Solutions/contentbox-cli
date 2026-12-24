<cfoutput>
<div id="comment_#comment.getCommentID()#" class="comment">
	<a name="comment_#comment.getCommentID()#"></a>
	<h4>
		<strong>#encodeForHTML( comment.getAuthor() )#</strong>
		<small><time>#comment.getDisplayCreatedDate()#</time></small>
	</h4>
	<div class="post-content">
		#comment.getDisplayContent()#
	</div>
</div>
</cfoutput>
