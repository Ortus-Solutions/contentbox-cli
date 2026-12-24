/**
 * @description@
 *
 * A theme is composed of the following pieces:
 *
 * /ThemeDirectory
 *  + Theme.cfc (This descriptor)
 *  / layouts (blog.cfm and pages.cfm are mandatory, search.cfm and maintenance.cfm are optional)
 *  / views (archives, entry, error, index, page are mandatory, notfound, search and maintenance are optional)
 *  / templates (category.cfm, comment.cfm and entry.cfm render collections with the quick helpers)
 *  / widgets (widgets that only live in this theme)
 *
 * Callbacks you can add: onActivation(), onDeactivation(), onDelete()
 *
 * Theme settings are managed by ContentBox in the admin:
 *
 * this.settings = [
 * 	{ name="Title", defaultValue="My Awesome Title", required="true", type="text", label="Title:" }
 * ];
 */
component {

	// Theme Variables
	this.name          = "@name@";
	this.description   = "@description@";
	this.version       = "@version@";
	this.author        = "@author@";
	this.authorURL     = "@authorURL@";
	// Screenshot URL, can be absolute or a file in this folder
	this.screenShotURL = "";
	// Theme Settings
	this.settings      = [];

}
