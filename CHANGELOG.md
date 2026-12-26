<!--
SPDX-FileCopyrightText: 2020 Zach Daniel

SPDX-License-Identifier: MIT
-->

# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](Https://conventionalcommits.org) for commit guidelines.

<!-- changelog -->

## [v1.9.0](https://github.com/ash-project/ash_json_api/compare/v1.8.0...v1.9.0) (2026-12-26)




### Features:

* include union tag in serialized output and add OpenAPI discriminator (#477) by kenzie04132 [(#477)](https://github.com/ash-project/ash_json_api/pull/477)

### Bug Fixes:

* [security] treat the filter on related and relationship routes as user input ([CVE-2026-154051](https://cna.erlef.org/cves/CVE-2026-154051.html), [GHSA-6f3x-5xr2-7x23](https://github.com/ash-project/ash_json_api/security/advisories/GHSA-6f3x-5xr2-7x23)) by [@zachdaniel](https://github.com/zachdaniel)

* pass a module as the parser's :multipart_to_params (#501) by grempe [(#501)](https://github.com/ash-project/ash_json_api/pull/501)

* handle empty keyset pages when building pagination links, fixes #492 by [@zachdaniel](https://github.com/zachdaniel)

* leave private arguments out of the JSON schema for request bodies (#498) by grempe [(#498)](https://github.com/ash-project/ash_json_api/pull/498)

* honor `derive_sort? false` on resources, fixes #494 by [@zachdaniel](https://github.com/zachdaniel)

* stop conflating nullability and required by [@zachdaniel](https://github.com/zachdaniel)

* pass delete route query_params to destroy actions (#491) by deep-c [(#491)](https://github.com/ash-project/ash_json_api/pull/491)

* don't crash on forbidden relationships in includes (#490) by diogomrts [(#490)](https://github.com/ash-project/ash_json_api/pull/490)

* allow client provided ids on creation (#486) by jmac03

* allow DELETE routes to run update actions (#460) by Jared Rice [(#460)](https://github.com/ash-project/ash_json_api/pull/460)

* document array query arguments in the bracketed form Plug decodes by [@zachdaniel](https://github.com/zachdaniel)

* document type constraints in OpenAPI schemas by [@zachdaniel](https://github.com/zachdaniel)

* don't emit an empty included for always_include_linkage alone by [@zachdaniel](https://github.com/zachdaniel)

* omit the OpenAPI requestBody for post routes that take no body input by [@zachdaniel](https://github.com/zachdaniel)

* apply field_names to the OpenAPI fields parameter example by [@zachdaniel](https://github.com/zachdaniel)

* Fix Elixir 1.20 / Erlang 29 compiler warnings (#479) by kenzie04132 [(#479)](https://github.com/ash-project/ash_json_api/pull/479)

* describe top-level links and jsonapi in OpenAPI responses (#476) by xantrac [(#476)](https://github.com/ash-project/ash_json_api/pull/476)

* include metadata schema in Open API spec (#474) by mossygrave [(#474)](https://github.com/ash-project/ash_json_api/pull/474)

* don't require open_api_spex to handle write requests by [@zachdaniel](https://github.com/zachdaniel)

* support require_attributes declaration properly by [@zachdaniel](https://github.com/zachdaniel)

* wrap OpenAPI errors response schema in an object (#468) by Lê Văn Xuân Hoàn [(#468)](https://github.com/ash-project/ash_json_api/pull/468)

* reject hidden fields in derived filters (#466) by diogomrts [(#466)](https://github.com/ash-project/ash_json_api/pull/466)

* thread the OpenAPI accumulator through a route's default_fields schema (#465) by Daniel Gollings [(#465)](https://github.com/ash-project/ash_json_api/pull/465)

## [v1.8.0](https://github.com/ash-project/ash_json_api/compare/v1.7.1...v1.8.0) (2026-10-25)




### Features:

* Implement `AshJsonApi.ToJsonApiError` for `Ash.Error.Query.NoSuchField` (#452) by AlphaKeks [(#452)](https://github.com/ash-project/ash_json_api/pull/452)

### Bug Fixes:

* render the update's error from delete_from_relationship by [@zachdaniel](https://github.com/zachdaniel)

* pass a list of ids for {:id, argument} relationship arguments given a list by [@zachdaniel](https://github.com/zachdaniel)

* accept a single resource identifier or null for to-one relationship routes by [@zachdaniel](https://github.com/zachdaniel)

* render to-one relationship routes as a single resource identifier by [@zachdaniel](https://github.com/zachdaniel)

* build the InvalidFilterValue detail without the error's message (#458) by grempe [(#458)](https://github.com/ash-project/ash_json_api/pull/458)

* answer 400 for query parameters with the wrong shape (#457) by grempe [(#457)](https://github.com/ash-project/ash_json_api/pull/457)

* don't crash on action mismatch in related routes by [@zachdaniel](https://github.com/zachdaniel)

* honor renames in path parameters and everywhere else by [@zachdaniel](https://github.com/zachdaniel)

* only offer range filter predicates on range fields by [@zachdaniel](https://github.com/zachdaniel)

* Fix infinite recursion (#453) by AlphaKeks [(#453)](https://github.com/ash-project/ash_json_api/pull/453)

* resolve sparse fieldset types through include paths and router domains (#450) by [@barnabasJ](https://github.com/barnabasJ) [(#450)](https://github.com/ash-project/ash_json_api/pull/450)

* stringify keys on custom json types by [@zachdaniel](https://github.com/zachdaniel)

## [v1.7.1](https://github.com/ash-project/ash_json_api/compare/v1.7.0...v1.7.1) (2026-07-07)




### Bug Fixes:

* don't include type-less resources in filter schemas by [@zachdaniel](https://github.com/zachdaniel)

## [v1.7.0](https://github.com/ash-project/ash_json_api/compare/v1.6.6...v1.7.0) (2026-06-23)




### Features:

* Add field visibility DSL (#440) by olivermt [(#440)](https://github.com/ash-project/ash_json_api/pull/440)

### Bug Fixes:

* Apply field_names mapping to OpenAPI filter schema (#444) by [@barnabasJ](https://github.com/barnabasJ) [(#444)](https://github.com/ash-project/ash_json_api/pull/444)

* Filter hidden fields from result when using the field hiding dsl (#442) by olivermt [(#442)](https://github.com/ash-project/ash_json_api/pull/442)

### Improvements:

* serialize non-resource-structs by [@zachdaniel](https://github.com/zachdaniel)

## [v1.6.6](https://github.com/ash-project/ash_json_api/compare/v1.6.5...v1.6.6) (2026-05-21)




### Bug Fixes:

* handle Union types in serialization by [@zachdaniel](https://github.com/zachdaniel)

* honor read action on related routes by [@zachdaniel](https://github.com/zachdaniel)

### Improvements:

* Expand page metadata with limit/offset (#434) by Kenneth Kostrešević [(#434)](https://github.com/ash-project/ash_json_api/pull/434)

## [v1.6.5](https://github.com/ash-project/ash_json_api/compare/v1.6.4...v1.6.5) (2026-04-13)




### Bug Fixes:

* remove '0' bulk index in error source pointers (#430) by gcugnet

## [v1.6.5](https://github.com/ash-project/ash_json_api/compare/v1.6.4...v1.6.5) (2026-04-13)




### Bug Fixes:

* remove '0' bulk index in error source pointers (#430) by gcugnet

## [v1.6.4](https://github.com/ash-project/ash_json_api/compare/v1.6.3...v1.6.4) (2026-03-27)




### Bug Fixes:

* don't accept private arguments over JSON:API endpoints by [@zachdaniel](https://github.com/zachdaniel)

* fix pagination for JSON:API related routes (#425) by Dgoz101 [(#425)](https://github.com/ash-project/ash_json_api/pull/425)

### Improvements:

* support mapping join resource keys to meta (#419) by lincolnhuls [(#419)](https://github.com/ash-project/ash_json_api/pull/419)

## [v1.6.3](https://github.com/ash-project/ash_json_api/compare/v1.6.2...v1.6.3) (2026-03-23)




### Improvements:

* support `field? :false` calculations by [@zachdaniel](https://github.com/zachdaniel)

* handle Reactor.Error.Invalid.RunStepError in error conversion (#424) by [@Torkan](https://github.com/Torkan) [(#424)](https://github.com/ash-project/ash_json_api/pull/424)

## [v1.6.2](https://github.com/ash-project/ash_json_api/compare/v1.6.1...v1.6.2) (2026-03-22)




### Bug Fixes:

* handle wrapper errors with empty inner errors list (#423) by [@barnabasJ](https://github.com/barnabasJ) [(#423)](https://github.com/ash-project/ash_json_api/pull/423)

### Improvements:

* support the new `public?` option on actions by [@zachdaniel](https://github.com/zachdaniel)

## [v1.6.1](https://github.com/ash-project/ash_json_api/compare/v1.6.0-rc.2...v1.6.1) (2026-03-17)




### Bug Fixes:

* content-negotiation: correct 406 and 415 error mapping (#418) by Victor [(#418)](https://github.com/ash-project/ash_json_api/pull/418)

* extract params from routes for GET actions (#416) by ascogeno [(#416)](https://github.com/ash-project/ash_json_api/pull/416)

## [v1.6.0-rc.2](https://github.com/ash-project/ash_json_api/compare/v1.6.0-rc.1...v1.6.0-rc.2) (2026-03-02)




### Improvements:

* add dedicated calculation argument transformer by [@zachdaniel](https://github.com/zachdaniel)

## [v1.6.0-rc.1](https://github.com/ash-project/ash_json_api/compare/v1.6.0-rc.0...v1.6.0-rc.1) (2026-03-02)




### Improvements:

* add builtin transformers `:camelize` and `:dasherize` by [@zachdaniel](https://github.com/zachdaniel)

## [v1.6.0-rc.0](https://github.com/ash-project/ash_json_api/compare/v1.5.1...v1.6.0-rc.0) (2026-03-02)




### Features:

* add field mapping utilities by [@zachdaniel](https://github.com/zachdaniel)

* add config to use correct `object` type for filter schemas by olivermt [(#413)](https://github.com/ash-project/ash_json_api/pull/413)

### Bug Fixes:

* object type + config for backwards compat + a regression in deps update (#413) by olivermt [(#413)](https://github.com/ash-project/ash_json_api/pull/413)

* BadMapError when page param is not using bracket notation (#407) by olivermt [(#407)](https://github.com/ash-project/ash_json_api/pull/407)

* Add with_all_related_resources to resource schemas (#406) by m0rt3nlund [(#406)](https://github.com/ash-project/ash_json_api/pull/406)

### Improvements:

* add an `error_handler` option by [@zachdaniel](https://github.com/zachdaniel)

## [v1.5.1](https://github.com/ash-project/ash_json_api/compare/v1.5.0...v1.5.1) (2025-11-19)




### Bug Fixes:

* ensure action inputs are sorted by [@zachdaniel](https://github.com/zachdaniel)

* fixing keyerror in GET /:id with includes (#400) by srikanthkyatham [(#400)](https://github.com/ash-project/ash_json_api/pull/400)

* fixing keyerror in GET /:id with includes by srikanthkyatham [(#400)](https://github.com/ash-project/ash_json_api/pull/400)

## [v1.5.0](https://github.com/ash-project/ash_json_api/compare/v1.4.45...v1.5.0) (2025-11-05)




### Features:

* Add pagination support for included relationships (#392) by srikanthkyatham

### Bug Fixes:

* skip forbidden fields during JSON:API serialization (#397) by [@shahryarjb](https://github.com/shahryarjb)

* implement Splode errors intead of using strings (#395) by Daniel Gollings

## [Unreleased]

### Features:

* **Paginated Relationships** - Add support for paginating included relationships via `included_page` query parameter

  You can now paginate relationships when including them in responses using the new `included_page[relationship.path][limit]` query parameter syntax. This helps manage response sizes when relationships contain many records.

  Configuration:
  ```elixir
  json_api do
    paginated_includes [:comments, [:author, :posts]]
  end
  ```

  Usage:
  ```
  GET /posts/1?include=comments&included_page[comments][limit]=10&included_page[comments][offset]=5
  ```

  The response will include pagination metadata in the relationship's `meta` object with fields like `limit`, `offset`, `count`, and `more?` depending on the pagination strategy used.

  See the [Paginated Relationships guide](documentation/topics/paginated-relationships.md) for complete documentation.

## [v1.4.45](https://github.com/ash-project/ash_json_api/compare/v1.4.44...v1.4.45) (2025-10-03)




### Bug Fixes:

* remove unnecessary warning for recursive embedded types (#386) by Scott Bennett [(#386)](https://github.com/ash-project/ash_json_api/pull/386)

* allow posting through related properly (#385) by Geoffrey Lessel [(#385)](https://github.com/ash-project/ash_json_api/pull/385)

* return correct id when posting through related by Geoffrey Lessel [(#385)](https://github.com/ash-project/ash_json_api/pull/385)

* empty includes should not crash (#383) by Cyprien Poisson [(#383)](https://github.com/ash-project/ash_json_api/pull/383)

* handle cross-domain fields[{type}] requests by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.44](https://github.com/ash-project/ash_json_api/compare/v1.4.43...v1.4.44) (2025-09-04)




### Bug Fixes:

* handle $ref type schemas by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.43](https://github.com/ash-project/ash_json_api/compare/v1.4.42...v1.4.43) (2025-09-03)




### Bug Fixes:

* don't use request bodies for get requests by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.42](https://github.com/ash-project/ash_json_api/compare/v1.4.41...v1.4.42) (2025-08-21)




### Bug Fixes:

* handle conflicting generated schema refs by [@zachdaniel](https://github.com/zachdaniel)

### Improvements:

* provide descriptions for routes #202 (#377) by [@marinakr](https://github.com/marinakr)

* support disambiguating embedded resource input type names by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.41](https://github.com/ash-project/ash_json_api/compare/v1.4.40...v1.4.41) (2025-08-18)




### Improvements:

* don't make `data` required unnecessarily by [@zachdaniel](https://github.com/zachdaniel)

* support `conn` option in test request functions by [@zachdaniel](https://github.com/zachdaniel)

* use default_fields as fields example by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.40](https://github.com/ash-project/ash_json_api/compare/v1.4.39...v1.4.40) (2025-08-07)




### Bug Fixes:

* recursive input types (#371) by [@barnabasJ](https://github.com/barnabasJ)

* include generic GET action arguments as query parameters in JSON schema (#368) by horberlan

### Improvements:

* use more idiomatic error messages on schema failures by [@zachdaniel](https://github.com/zachdaniel)

* handle infinitely nested embeds via refs by [@zachdaniel](https://github.com/zachdaniel)

* make error clearer for unused route params by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.39](https://github.com/ash-project/ash_json_api/compare/v1.4.38...v1.4.39) (2025-07-29)




### Bug Fixes:

* remove default case for class: :forbidden (#367) by Philip Capel

## [v1.4.38](https://github.com/ash-project/ash_json_api/compare/v1.4.37...v1.4.38) (2025-07-22)




### Bug Fixes:

* check for impl for all classes of errors. (#365) by [@barnabasJ](https://github.com/barnabasJ)

* make composite primary key path param behavior opt-in by [@zachdaniel](https://github.com/zachdaniel)

* properly apply fetch/get logic on records w/ composite primary keys by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.37](https://github.com/ash-project/ash_json_api/compare/v1.4.36...v1.4.37) (2025-07-17)




### Bug Fixes:

* uniq linkage for display, but only when necessary by [@zachdaniel](https://github.com/zachdaniel)

* explicit linkage of empty relationships (#357) by Cyprien Poisson

### Improvements:

* add always_include_linkage param to resources (#362) by Cyprien Poisson

## [v1.4.36](https://github.com/ash-project/ash_json_api/compare/v1.4.35...v1.4.36) (2025-06-25)




### Bug Fixes:

* expect fields in meta by [@zachdaniel](https://github.com/zachdaniel)

* handle relationship inputs w/o `id` in them by [@zachdaniel](https://github.com/zachdaniel)

* improve error handling around invalid relationship inputs by [@zachdaniel](https://github.com/zachdaniel)

* fix pattern match error while validating relationship inputs by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.35](https://github.com/ash-project/ash_json_api/compare/v1.4.34...v1.4.35) (2025-06-18)




### Improvements:

* add a guide on modify_conn by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.34](https://github.com/ash-project/ash_json_api/compare/v1.4.33...v1.4.34) (2025-06-10)




### Bug Fixes:

* properly include source pointers for generic actions by [@zachdaniel](https://github.com/zachdaniel)

## [v1.4.33](https://github.com/ash-project/ash_json_api/compare/v1.4.32...v1.4.33) (2025-05-30)




### Improvements:

* add support for decimal serialization

## [v1.4.32](https://github.com/ash-project/ash_json_api/compare/v1.4.31...v1.4.32) (2025-05-22)




### Bug Fixes:

* wrap includes configuration list

## [v1.4.31](https://github.com/ash-project/ash_json_api/compare/v1.4.30...v1.4.31) (2025-05-15)




### Bug Fixes:

* use string names for parameters everywhere in open api spec

* handle more cases where path params collide w/ query params

### Improvements:

* more consistency for route & query params

## [v1.4.30](https://github.com/ash-project/ash_json_api/compare/v1.4.29...v1.4.30) (2025-04-29)




### Bug Fixes:

* include resource in all formatted routes

* use `flat_map` for resources

* include routes from resources in formatted routes

* add description to map types

### Improvements:

* add `authorize_update_destroy_with_error?` config

* use union descriptions if present

## [v1.4.29](https://github.com/ash-project/ash_json_api/compare/v1.4.28...v1.4.29) (2025-04-21)




### Bug Fixes:

* don't add routes task alias for phoenix 1.8

* Remove unused `plug_opts` key in formatted routes and simplify route label

* Add a `label` key to generated formatted routes

* correct json_write_schema call order (#325)

* correct json_write_schema call order

## [v1.4.28](https://github.com/ash-project/ash_json_api/compare/v1.4.27...v1.4.28) (2025-04-15)




### Improvements:

* config swagger to use bearer auth (#324)

## [v1.4.27](https://github.com/ash-project/ash_json_api/compare/v1.4.26...v1.4.27) (2025-04-11)




### Improvements:

* remove need for Module.concat

## [v1.4.26](https://github.com/ash-project/ash_json_api/compare/v1.4.25...v1.4.26) (2025-04-11)




### Improvements:

* add `before_dispatch` option to `AshJsonApi.Router`

* support new verified routes behaviour in phx 1.8

## [v1.4.25](https://github.com/ash-project/ash_json_api/compare/v1.4.24...v1.4.25) (2025-04-11)




### Bug Fixes:

* don't show exception messages in NoSuchInput

## [v1.4.24](https://github.com/ash-project/ash_json_api/compare/v1.4.23...v1.4.24) (2025-04-09)




### Bug Fixes:

* properly determine aggregate filter types

* attribute descriptions may not be present

### Improvements:

* Support UUIDv7, Time type in AshJsonApi.OpenApi (#322)

* Refactor filter_type/2 of OpenAPI with raw_filter_type/2 (#319)

* Check :description also in AshJsonApi.OpenApi.unwrap_any_of/1 (#318)

* Add description in filter_type/2, raw_filter_type/2 (#315)

* Preserve description with anyOf (#314)

* Impl serializing with load (#313)

* Add description of attributes in OpenAPI.resource_write_attribute_type/3 (#311)

## [v1.4.23](https://github.com/ash-project/ash_json_api/compare/v1.4.22...v1.4.23) (2025-03-25)




### Bug Fixes:

* move additionalProperties into schema, not properties

### Improvements:

* support more types in OpenApi (#304)

## [v1.4.22](https://github.com/ash-project/ash_json_api/compare/v1.4.21...v1.4.22) (2025-03-19)




### Bug Fixes:

* remove accidentally commited future code

### Improvements:

* handle NewTypes in write attributes

* add `additionalProperties: false` where possible

## [v1.4.21](https://github.com/ash-project/ash_json_api/compare/v1.4.20...v1.4.21) (2025-03-18)




### Bug Fixes:

* properly handle nested `anyOf` statements in open api

* show predicate functions in open api spec

## [v1.4.20](https://github.com/ash-project/ash_json_api/compare/v1.4.19...v1.4.20) (2025-03-11)




### Bug Fixes:

* display primary keys for embedded resources

## [v1.4.19](https://github.com/ash-project/ash_json_api/compare/v1.4.18...v1.4.19) (2025-02-11)




### Bug Fixes:

* Use debug log level for errors by default (#289)

* ensure that update actions don't require all inputs

* apply default_fields to included relationships

### Improvements:

* add calculation inputs to openapi filter spec

* Include source pointer in the debug logs

## [v1.4.18](https://github.com/ash-project/ash_json_api/compare/v1.4.17...v1.4.18) (2025-01-29)




### Improvements:

* On igniter install modify project aliases with expanded routes task (#282)

* Add task for printing ash json routes (#281)

## [v1.4.17](https://github.com/ash-project/ash_json_api/compare/v1.4.16...v1.4.17) (2025-01-27)




### Bug Fixes:

* don't display calculations just because they are loaded

* use 404 for `Ash.Error.Query.NotFound`

* properly fall back to `filter` or nothing for built-in not Found

* required attributes being marked as nullable in OpenAPI output (#269)

## [v1.4.16](https://github.com/ash-project/ash_json_api/compare/v1.4.15...v1.4.16) (2024-12-23)




### Improvements:

* make testing helpers public and document them

* deprecate the DSL router configuration

## [v1.4.15](https://github.com/ash-project/ash_json_api/compare/v1.4.14...v1.4.15) (2024-12-20)




### Bug Fixes:

* only use route's fields on top level records

* nested boolean filters accept a list of filters, not a single filter

* encode primary key always when encoding resources as values

### Improvements:

* make igniter optional

## [v1.4.14](https://github.com/ash-project/ash_json_api/compare/v1.4.13...v1.4.14) (2024-11-24)




### Bug Fixes:

* add opts to all Ash.load calls (#260)

## [v1.4.13](https://github.com/ash-project/ash_json_api/compare/v1.4.12...v1.4.13) (2024-11-04)




### Bug Fixes:

* mark filters as deepObject

* support `null` input for non-required attributes

### Improvements:

* fix relationship representation & descriptions in open api schema

* add `sort_included` query parameter

* add sort_included query parameter

* accept arbitrary filters (by making it a stupid text field)

## [v1.4.12](https://github.com/ash-project/ash_json_api/compare/v1.4.11...v1.4.12) (2024-10-21)




### Bug Fixes:

* hide private arguments in open api (#247)

## [v1.4.11](https://github.com/ash-project/ash_json_api/compare/v1.4.10...v1.4.11) (2024-10-14)




### Improvements:

* add type handler for NaiveDatetime

## [v1.4.10](https://github.com/ash-project/ash_json_api/compare/v1.4.9...v1.4.10) (2024-10-10)




### Improvements:

* set status only if it hasn't already been set

* better examples for `fields` parameter

## [v1.4.9](https://github.com/ash-project/ash_json_api/compare/v1.4.8...v1.4.9) (2024-09-27)




### Bug Fixes:

* properly strip double slashes from base_route prefixes

* properly render post to relationship and friends in open api spec

* support keyset & offset pagination when mixed in open api schema

### Improvements:

* support providing the open api schema as a file

## [v1.4.8](https://github.com/ash-project/ash_json_api/compare/v1.4.7...v1.4.8) (2024-09-16)




### Bug Fixes:

* don't access `message` key of `InvalidKeyset` errors

### Improvements:

* upgrade to latest igniter functions and version

## [v1.4.7](https://github.com/ash-project/ash_json_api/compare/v1.4.6...v1.4.7) (2024-09-04)




### Bug Fixes:

* decode path parameters automatically

## [v1.4.6](https://github.com/ash-project/ash_json_api/compare/v1.4.5...v1.4.6) (2024-08-26)




### Bug Fixes:

* don't intercept typed structs

* properly check for domain inclusion in json api router when installing

### Improvements:

* support new struct types w/ constraints

## [v1.4.5](https://github.com/ash-project/ash_json_api/compare/v1.4.4...v1.4.5) (2024-08-20)




### Bug Fixes:

* properly discover all necessary filter schemas

### Improvements:

* optimize post-operation field loading logic

* don't show tags for resources w/o routes in schema

## [v1.4.4](https://github.com/ash-project/ash_json_api/compare/v1.4.3...v1.4.4) (2024-08-16)




### Improvements:

* support nested `base_route`s

## [v1.4.3](https://github.com/ash-project/ash_json_api/compare/v1.4.2...v1.4.3) (2024-08-08)




### Improvements:

* new `AshJsonApi.Type` behaviour, and support returning regular maps

## [v1.4.2](https://github.com/ash-project/ash_json_api/compare/v1.4.1...v1.4.2) (2024-08-08)




### Bug Fixes:

* use a list when calling `Module.concat`

## [v1.4.1](https://github.com/ash-project/ash_json_api/compare/v1.4.0...v1.4.1) (2024-07-30)




### Improvements:

* properly install domain with `Module.concat` in AshJsonApi router

* include multipart parser in installer

## [v1.4.0](https://github.com/ash-project/ash_json_api/compare/v1.3.8...v1.4.0) (2024-07-30)

### Features:

- [`Ash.Type.File`] Ash.Type.File support (#214)

See `AshJsonApi.Plug.Parser` for usage information.

### Bug Fixes:

- [attributes] reject allow_nil_input fields in required_write_attributes (#219)

- [Open API] properly document query_params from generic routes in open api spec

- [Open API] only include referenced resource types in definitions

- [Open API] properly spec (and test the spec) for actions that return resources

## [v1.3.8](https://github.com/ash-project/ash_json_api/compare/v1.3.7...v1.3.8) (2024-07-22)

### Bug Fixes:

- [`AshJsonApi.Router`] don't double escape `modify_open_api`

### Improvements:

- [`AshJsonApi.Router`] automatically infer the `prefix` instead of relying on configuration

- [`mix ash.patch.extend`] add `AshJsonApi` extender

- [`mix ash_json_api.install`] add installer for AshJsonApi

## [v1.3.7](https://github.com/ash-project/ash_json_api/compare/v1.3.6...v1.3.7) (2024-07-15)

### Bug Fixes:

- [open api] escape `modify_open_api_schema` option since it can be a 3/tuple

- [errors] handle unknown errors in `log_errors/2`

- [serialization] relationship resource identifiers don't need to check the `id` type

- [serialization] properly reference related record in linkage

- [serialization] ensure id is always coming back as a string

## [v1.3.6](https://github.com/ash-project/ash_json_api/compare/v1.3.5...v1.3.6) (2024-07-08)

### Bug Fixes:

- [open api] properly match enum types on input/output

- [errors] Avoid raising the condition converting the regex to string. (#204)

### Improvements:

- [content type negotation] honor `allow_all_media_type_params?` in `content-type` as well

## [v1.3.5](https://github.com/ash-project/ash_json_api/compare/v1.3.4...v1.3.5) (2024-07-06)

### Bug Fixes:

- [bugfix] use `conn.private`, not `conn[:private]`

## [v1.3.4](https://github.com/ash-project/ash_json_api/compare/v1.3.3...v1.3.4) (2024-07-05)

### Bug Fixes:

- [errors] add leading slash to JSON pointer in schema errors (#199)

- [open api] avoid failing openapi generation for non existing resource actions (#198)

## [v1.3.3](https://github.com/ash-project/ash_json_api/compare/v1.3.2...v1.3.3) (2024-07-04)

### Bug Fixes:

- [serialization] ensure generic action bodies, both in & out are serialized properly

- [open api] properly fetch nested types

- [open api] show embedded types when used with `:struct`

- [open api] ensure `action.require_attributes` is stringified in json schema

- [fields parameter] honor resource-level default_fields

## [v1.3.2](https://github.com/ash-project/ash_json_api/compare/v1.3.1...v1.3.2) (2024-07-02)

### Bug Fixes:

- [routes] ensure that context is threaded through for all actions

- [open api] properly require `success` in return-less actions

- [open api] typo when checking for resource's derive_filter? flag

- [open api] not all accepted attributes have to be public

- [open api] fix sort regex to be a valid regex

- [open api] don't use `anyOf` for nullability

- [open api] don't generate bodies for delete requests

- [open api] use `Enum.uniq` when uwnrapping any_of types

- [open api] detect all cases where a filter must be generated

### Improvements:

- [open api] use empty example for filter

- [routes] support for query parameters using `query_params` route option

## [v1.3.1](https://github.com/ash-project/ash_json_api/compare/v1.3.0...v1.3.1) (2024-07-01)

### Bug Fixes:

- [open api] use strings for enum values

- [open api] use `strings` for includes/sort properly, add regex for sort

## [v1.3.0](https://github.com/ash-project/ash_json_api/compare/v1.2.2...v1.3.0) (2024-06-28)

### Features:

- [calculations] add support for calculation inputs via field_inputs query param (#187)

- [routes] support generic actions with no returns in routes

- [routes] support `modify_conn/4`

- [routes] support `:read` actions in `:post` request

- [routes] generic action support for all basic route types

- [routes] new `route/3` type for arbitrary generic actions

- [AshJsonApi.Resource] support `derive_filter?` on both resource and route level

- [AshJsonApi.Resource] support `derive_sort?` on both resource and route level

### Improvements:

- [OpenApi] implement `Ash.Type.Map` json schema

- [OpenApi] support unions in schemas

- [OpenApi] use "any object" type for filter in json schema

- [OpenApi] fully specify filter in open api schema

- [OpenApi] show all sortable fields in json schema

- [OpenApi] Use resource descriptions in generated schema files if present (#184)

- [OpenApi] show embeds in json schema and openapi

- [errors] Add defimpl for NoSuchInput error (#181)

## [v1.2.2](https://github.com/ash-project/ash_json_api/compare/v1.2.1...v1.2.2) (2024-06-19)

### Bug Fixes:

- [include] properly still perform includes on record fetched from path

### Improvements:

- [OpenApi] newtype/enum support for json_schema as well

- [OpenApi] render enums as enums in open api

## [v1.2.1](https://github.com/ash-project/ash_json_api/compare/v1.2.0...v1.2.1) (2024-06-18)

### Bug Fixes:

- [routes] don't raise error including on get related endpoints

- [routes] validate relationships from routes at compile time

- [errors] don't show exceptions if `show_raised_errors?` is `false`

- [errors] add missing fields from `InvalidField`

- [OpenApi] don't expose `action.name` over api docs

- [AshJsonApi.Domain] resource comes from the route on domains

### Improvements:

- [routes] support `name` on `routes`, use in description and operationId

- [AshJsonApi.Resource] verify includes list at compile time

- [AshJsonApi.Domain] allow setting a `resource` second option on domain's `base_route` entity

## [v1.2.0](https://github.com/ash-project/ash_json_api/compare/v1.1.2...v1.2.0) (2024-06-11)

### Features:

- [AshJsonApi.Domain] add `base_route` constructor to domain router

### Bug Fixes:

- [AshJsonApi.Resource] properly reflect that `default: false` makes a non required attribute

- [AshJsonApi.Resource] non-public attributes can be accepted and required in 3.0

- [AshJsonApi.Resource] support `require_attributes` in json schema

- [AshJsonApi.Resource] ensure that resource-level default_fields are honored

### Improvements:

- [attributes] non-public attributes can be accepted in 3.0

## [v1.1.2](https://github.com/ash-project/ash_json_api/compare/v1.1.1...v1.1.2) (2024-06-05)

### Bug Fixes:

- [includes] ensure we don't drop includes (as a result of deduplicating them)

## [v1.1.1](https://github.com/ash-project/ash_json_api/compare/v1.1.0...v1.1.1) (2024-06-05)

### Bug Fixes:

- [includes] deduplicate includes list while building it

### Improvements:

- [metadata] add ability to supply custom route metadata (#152)

## [v1.1.0](https://github.com/ash-project/ash_json_api/compare/v1.0.0...v1.1.0) (2024-05-24)

### Features:

- [AshJsonApi.Domain] support routes defined on the domain

## [v1.0.0](https://github.com/ash-project/ash_json_api/compare/v1.0.0...v0.34.2)

This changelog has been restarted. See `/documentation/0.x-CHANGELOG.md` for previous changelogs.

### Breaking Changes:

- [AshJsonApi.Resource] relationship routes now depend on the action taking an argument with the same name as the relationship. See the upgrade for more.

- [AshJsonApi.ToJsonApiError] Introduced `AshJsonApi.ToJsonApiError` to convert errors to JSON API errors. This brings it more in line with other Ash extensions.

### Improvements:

- [AshJsonApi.Resource] create/update/destroy actions now use bulk operations
- [AshJsonApi.Router] router is now a dynamic hand-written router. This prevents compile time dependencies.
- [AshJsonApi.Error] honor path when building source pointers
