# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

* * *

## [Unreleased]

### Changed

- **BREAKING** `contentbox install` installs the `contentbox-site` package and no longer starts or opens the server: ContentBox 7 has no web installer, a site that is not set up answers with an error. Give `adminEmail` or run `contentbox setup` to start it
- The BoxLang server installs `bx-password-encrypt`, which replaces the BCrypt module of ContentBox 6
- The BoxLang server installs `bx-image`, which the media manager image editor needs

### Fixed

- `contentbox setup` failed with "The server you requested was not found" on a new site, because it restarted a server that did not exist yet
- `contentbox setup` checks the administrator password against the ContentBox rules (8 or more characters with a digit, an uppercase letter, a lowercase letter and a symbol) before it touches anything, so a weak password no longer waits for a first start that fails. The password is kept exactly as typed, spaces included

### Added

- `contentbox setup`: runs the migrations, creates the administrator and the default site through the first-start setup of ContentBox 7 (the `CONTENTBOX_ADMIN_*` variables), waits for the site and removes the admin password from the `.env`. New `SetupEnvironment` model. `install` and `install-wizard` can run it as their last step (`adminEmail`, `adminUsername`, `adminPassword`)
- The end to end run does the setup, logs in to the admin with BX Playwright and uploads the video and screenshots as workflow artifacts for every database
- A ContentBox ASCII banner with gradient themes on `contentbox help`, `contentbox install` and `contentbox install-wizard`
- `Banner` model with unit specs (22 specs in total)
- PostgreSQL: the CLI ships `PostgresLowercaseGrammar` (a qb grammar that lowercases every identifier) and `contentbox install` writes `DB_GRAMMAR=PostgresLowercaseGrammar@contentbox-cli` into `.env`, so the ContentBox migrations create lowercase tables and columns that the ORM can find. The installer and the wizard tell PostgreSQL users what was set and why. Other databases keep the default grammar. 8 new specs
- MockBox style specs for `contentbox install` and `contentbox install-wizard` (27 specs), run against a recording fake shell in `tests/resources`
- `contentbox create theme` and `contentbox create widget` generate a theme and a widget in `modules_app/contentbox-custom/_themes` and `_widgets`
- `Scaffolder` model that does the file generation for `create module|theme|widget`, with 17 unit specs
- `e2e.yml` workflow and `tests/e2e/e2e.sh`: a fresh install, migrations and boot on SQLite, MySQL 8, SQL Server and PostgreSQL (allowed to fail until CONTENTBOX-1570), on every push to `development`, daily and on demand

### Changed

- `contentbox install` moves ContentBox from `lib/modules/contentbox` to `modules/contentbox` when the installer puts it in the wrong place (the 7.2.0-snapshot installers do, CONTENTBOX-1583), and fixes the install path in the site's `box.json`. New `InstallLayout` model with 7 unit specs
- CI runs the unit specs on bx-cli (`ortus-boxlang/setup-boxlang` with `with-commandbox`) and uses current action versions
- The release workflow runs on `ortus-boxlang/setup-boxlang` with bx-cli, and both release and snapshot use `actions/checkout@v6`

### Fixed

- The build wrote its zips to the root of the filesystem on BoxLang, because `directoryExists( "" )` is true there

## [2.0.0]

### Changed

- **BREAKING** ContentBox CLI now supports BoxLang only, with the `bx-orm` 2 module (Hibernate 7). The deployed server is always BoxLang
- **BREAKING** `contentbox install` and `install-wizard`: the `cfmlEngine` argument is replaced by `boxlangVersion` (`1`, `1.20.1`, `be`)
- **BREAKING** `contentbox install` default `contentboxVersion` is now `7`
- The deploy server installs the BoxLang modules ContentBox needs (`bx-orm`, `bx-compat-cfml`, `bx-mail`, `bx-pdf`, `bx-esapi`) plus the JDBC module of your database (`bx-mysql`, `bx-postgresql` or `bx-mssql`)
- The `.env` is generated with current Hibernate 7 dialects and a `DB_SCHEMA` entry
- `build/Tests.cfc` now runs real TestBox specs

### Removed

- **BREAKING** Lucee and Adobe ColdFusion support, including the Lucee extension and Adobe `cfpm` server setup and the Lucee 5 MySQL 8 workaround
- **BREAKING** `cfmlPassword` argument and the `CFCONFIG_ADMINPASSWORD` env entry, BoxLang has no engine administrator
- **BREAKING** HyperSonicSQL and MySQL 5 databases
- The `-Dcom.sun.net.ssl.enableECC=false` JVM argument on the deployed server, it breaks TLS to SQL Server 2022

### Added

- `SQLite` database (`bx-sqlite`, file based). `databaseUsername` and `databasePassword` are only required for server databases and `databaseName` defaults to `data/contentbox.sqlite`
- `Oracle` profile for BoxLang (`bx-oracle`, Hibernate 7 `OracleDialect`), not tested
- `models/EnvironmentBuilder` with unit tests for database profiles, `.env` generation and BoxLang module selection

## [1.10.0] - 2026-09-11

### Added

- Agent skills
- New CommandBox Migrations and CommandBox BoxLang support
- Repository-specific AI coding instructions

## [1.9.0] - 2025-06-16

### Changed

- Removal of `-Dfile.encoding=UTF8` as it's the default on modern JVMs

### Fixed

- Syntax updates on manager command.
- box.json version snapshot build id

## [1.8.0] - 2025-03-18

### Added

- BoxLang prep
- Adobe 2025 Support

### Fixed

- Multiple lucee engines selected on the installer wizard
- Add missing `"commandbox-migrations": "^4.0.0"` dependency

## [1.7.0] - 2025-03-02

### Fixed

- Adobe 2021 support was not working correctly for `onServerInstall` method
- PostgreSQL jdbc driver update on installer

## [1.6.0] - 2024-03-19

### Added

- Adobe 2023 Support
- Lucee 6 Support
- Dropped Adobe 2016 since this was deprecated already
- ContentBox 6 default version

### Updates

- Updated Database Drivers for: MySQL, MSSQL, Hypersonic

### Fixed

- ContentBox 6 was not the default and migrations was not running correctly

* * *

## [1.5.2] - 2024-02-16

### Fixed

- Temporary fix for the ORM extension not being discovered due to lucee bug on jvm args.

## [1.5.1] - 2024-02-10

### Fixed

- Updated github actions for consistency
- `box` binary removed, not sure why it was there in the first place

## [v1.5.0] => 2023-DEC-14

### Added

- New Migrations approach of ContentBox 6
- New Ortus ORM extension on Lucee
- Updated server properties according to new standards

## [v1.4.0] => 2022-APR-05

### Fixed

- Fix password error prompts

### Added

- Mask the installer password inputs

* * *

## [v1.3.2] => 2022-MAR-31

### Fixed

- Don't run migrations on new installs

* * *

## [v1.3.1] => 2022-MAR-31

### Fixed

- Boolean.len() failing, switching to len( boolean )

* * *

## [v1.3.0] => 2022-MAR-31

### Added

- New argument `deployServer` so you can choose to deploy or not a CommandBox server when installing ContentBox

* * *

## [v1.2.0] => 2022-FEB-18

### Added

- Added Adobe 2021 support for cfpm

* * *

## [v1.1.0] => 2021-DEC-03

### Added

- Run initial migrations once ContentBox has been installed
- Ability to input a ContentBox version to install via the `install-wizard` command.

* * *

## [v1.0.0] => 2021-SEP-07

- The initial creation of a separate CommandBox project
- Misspelling on database port for Microsoft SQL server.
- `appcfc` missing variable when updating Lucee + MySQL 8 bug for DDL creation.

[Unreleased]: https://github.com/Ortus-Solutions/contentbox-cli/compare/v1.10.0...HEAD

[1.10.0]: https://github.com/Ortus-Solutions/contentbox-cli/compare/v1.9.0...v1.10.0

[1.9.0]: https://github.com/Ortus-Solutions/contentbox-cli/compare/v1.8.0...v1.9.0

[1.8.0]: https://github.com/Ortus-Solutions/contentbox-cli/compare/v1.7.0...v1.8.0

[1.7.0]: https://github.com/Ortus-Solutions/contentbox-cli/compare/v1.6.0...v1.7.0

[1.6.0]: https://github.com/Ortus-Solutions/contentbox-cli/compare/v1.5.2...v1.6.0

[1.5.2]: https://github.com/Ortus-Solutions/contentbox-cli/compare/v1.5.1...v1.5.2

[1.5.1]: https://github.com/Ortus-Solutions/contentbox-cli/compare/e199c386dc5d1b262f9259d6824df5fa7dfdd77e...v1.5.1
