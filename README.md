# ContentBox CLI

This is the official ContentBox CLI for interacting with ContentBox headless instances and also for allowing you to create and manage ContentBox installations.

## LICENSE

Apache License, Version 2.0.

## SYSTEM REQUIREMENTS

- CommandBox 5.1+

## Installation

Install the commands via CommandBox like so:

```bash
box install contentbox-cli
```

## Usage

You can use the CLI for many thing like installing ContentBox, creating widgets, themes, and much more.  More importantly, the CLI is the official way to install ContentBox from version 5 forwards.  ContentBox runs on [BoxLang](https://boxlang.io) only, and this CLI sets up everything for you: the BoxLang server, its modules, your database connection and the ContentBox migrations.

### Installing ContentBox

We have created the `install` and the `install-wizard` commands so you can easily install ContentBox on any OS, on BoxLang with any supported database.  Here is what we support:

#### Supported Runtime

- BoxLang 1.x (with the `bx-orm` 2 module, which is installed for you)

> **Upgrading from 1.x?** Version 2 removed Lucee and Adobe ColdFusion, the `cfmlEngine` and `cfmlPassword` arguments, and the HyperSonicSQL and MySQL 5 databases. Oracle is still supported and SQLite is new. See the [changelog](changelog.md).

#### Supported Databases

- MySQL 8+
- PostgreSQL 13+
- Microsoft SQL Server 2019+
- Oracle (the profile is included but not tested in 2.0.0)
- SQLite (file based, no host or credentials)

#### Pre-Requisites

Before using the commands you must do two things:

1. Create an empty directory with a name of your choice, and startup the CommandBox shell inside of it.
2. Create an empty database in your RDBMS of your choice and make sure you have the connection credentials handy.

```bash
# Start the CommandBox shell
box
# Create and move into the directory where we will install your site
mkdir --cd mySite
```

#### Install vs Install Wizard

The `install` command is meant to be used without user interactivity. It is great for automation and setting up ContentBox sites with no user input.  The `install-wizard` command is meant to be used as a wizard that will guide you through the installation process.

```bash
# Automated install
contentbox install name="MySite" databaseType="MySQL8" databaseUsername="root" databasePassword="mysql"

# Wizard install
contentbox install-wizard
```

#### Installation Arguments

The `install` command has several arguments you can use in order to install ContentBox. Please note the arguments with the `required` prefix.

- `required name` - The name of the site
- `boxlangVersion = "1"` - The BoxLang version to deploy on CommandBox: `1`, `1.20.1` or `be`
- `coldboxPassword = "contentbox"` - The password to seed the ColdBox application with
- `required databaseType` - The database type you are installing against
- `databaseHost = "localhost"` - The host location for your database
- `databasePort=""` - The database port
- `required databaseUsername` - The database connection useranme
- `required databasePassword` - The database connection password
- `databaseName = "contentbox"` - The name of the database
- `boolean production = false` - Is this a development site or a production site
- `boolean deployServer = true` - If true, we will deploy a BoxLang server on CommandBox in the directory you chose for installation. Else, we just prepare everything for you to run the folder on your own BoxLang runtime.
- `boolean verbose = false` - Verbose logging to the cli
- `contentboxVersion = "7"` - The ContentBox installer version to install

The available RDBMS are:

- `MySQL8`
- `MicrosoftSQL`
- `PostgreSQL`
- `Oracle`
- `SQLite`

Once you run the command, this command will do the following procedures:

- Install a `contentbox-site`
- Install `coldbox`
- Install all ContentBox dependency modules
- Create an `.env` in the root with the appropriate secrests and credentials to your database
- Create a `box.json` in your root configured with all dependencies and migrations connection information to your database
- Create a `server.json` in your root configured for BoxLang, with the `bx-orm`, mail, pdf and JDBC driver modules for your database.
- Connect and verify to your database and install the database migrations table
- If you chose to deploy the server, we will configure, deploy and startup a CommandBox server running BoxLang.

That's it, enjoy ContentBox.

#### Examples

Here are some example commands for installation:

```bash
# Install against MySQL 8
contentbox install name="MySite" databaseType="MySQL8" databaseUsername="root" databasePassword="mysql"

# Install against MySQL 8 on a specific BoxLang version
contentbox install name="MySite" boxlangVersion="1.20.1" databaseType="MySQL8" databaseUsername="root" databasePassword="mysql"

# Install against Microsoft SQL Server
contentbox install name="MySite" databaseType="MicrosoftSQL" databaseUsername="sa" databasePassword="sqlserver"

# Install against SQLite, databaseName is the path of the database file and defaults to data/contentbox.sqlite
contentbox install name="MySite" databaseType="SQLite"

# Install against PostgreSQL
contentbox install name="MySite" databaseType="PostgreSQL" databaseUsername="myRole" databasePassword="myPassword"
```

> **PostgreSQL note:** qb quotes every identifier it creates, and PostgreSQL folds the unquoted names ContentBox uses to lowercase. For PostgreSQL the installer writes `DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli` into your `.env`, which makes the migrations create every table and column in lowercase. Keep that setting for the life of the database, otherwise later migrations create mixed case names again.

----


# CREDITS & CONTRIBUTIONS

I THANK GOD FOR HIS WISDOM FOR THIS PROJECT

## THE DAILY BREAD

"I am the way, and the truth, and the life; no one comes to the Father, but by me (JESUS)" Jn 14:1-12

