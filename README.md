# fsa-open-api

API definitions for Film Site Access: the TM Forum Open API specifications that Film Site
Access uses, and code generated from them. The specification comes first; code follows from
it (quality rule 09-05, *contract first*).

## Contents

| Path | What it is |
|---|---|
| `tmf` | TM Forum Open APIs, one folder per API: what FSA uses it for and, where we have them, the specification, the Postman collection and the reference implementation kit as published by TM Forum. See [`tmf/README.md`](tmf/README.md) |
| `fsa` | The Film Site Access API, where no TM Forum Open API covers the resource |
| `docs` | How FSA information objects map to TM Forum resources, starting with [ActivityAssignment and TMF713](docs/activity-assignment.md) |
| `generated/Tmf674.Server` | ASP.NET Core 8 server generated from TMF674 Geographic Site |
| `generated/Contracts` | A second generator output from TMF674, moved from `src/Contracts/Generated` in fsa-backend |
| `package.json`, `openapitools.json` | OpenAPI Generator, pinned to version 7.21.0 |
| `tools` | Checks of the backend against the FSA definition |

| Specification | Release | Used for |
|---|---|---|
| [TMF674 Geographic Site Management](tmf/TMF674-geographic-site) | 19.5 | Locations (version 0.4 in the MVP roadmap) |
| [TMF713 Work Management](tmf/TMF713-work-management) | 4.0.0 beta | Activity assignments: activities from version 0.5 and access requests from 0.6 (`work` in the FSA API, ADR 0037, 0038) |

The other TM Forum APIs in [`tmf`](tmf/README.md) are documented, but their specification files aren't in the repository yet. For TMF620, TMF629, TMF632, TMF634, TMF638, TMF639, TMF641, TMF669, TMF672, TMF720 and TMF771 there is a TM Forum Postman collection, a reference implementation kit, or both; most are version 5.

## Run a TM Forum reference implementation

Requires Docker Desktop. A reference implementation is a mock of a TM Forum API, for trying the app or backend against the standard before FSA implements it:

```bash
./tmf/TMF632-party/ri/run.sh
```

See [reference implementations](tmf/README.md#reference-implementations) for ports, resetting the data and the certificate the version 4 kits need.

The TMF674 files were moved from fsa-backend, where they were in `openapi/tmf`, `src/Tmf674.Server` and
`src/Contracts`. The backend doesn't reference the generated code yet.

## Generate

Requires Node.js and Java (for OpenAPI Generator).

```bash
npm install
npx openapi-generator-cli generate -i tmf/TMF674-geographic-site/TMF674.yaml -g aspnetcore \
  --additional-properties aspnetCoreVersion=8.0 -o generated/Tmf674.Server
```

Don't edit generated files by hand; change the specification or the generator settings and
generate again. Files listed in a folder's `.openapi-generator-ignore` are kept.

## Build the generated server

Requires the .NET 8 SDK.

```bash
dotnet build generated/Tmf674.Server/src/Org.OpenAPITools
```

## Film Site Access API

`fsa/film-site-access.yaml` (OpenAPI 3.0.3) defines the API that Film Site Access defines
itself, where no TM Forum Open API covers the resource: sign-up, email verification, login
and logout, emergencies, a location's emergency area, customer onboarding, importing individuals,
and the current measure of a data quality rule. Film Site Access uses a TM Forum Open API wherever one
fits, so a resource belongs here only when no API in [`tmf`](tmf/README.md) covers it. It follows
TM Forum conventions (`@type`, `@referredType`, the TM Forum `Error`). The decisions behind
it are the ADRs in fsa-backend, `doc/decisions`.

It also holds the subset of TM Forum resources that the backend implements, in the TM Forum
shape, for example parties and party roles (TMF632, TMF669) and, from version 0.21.0,
locations as TMF674 `geographicSite` (UC-FSA-7a, fsa-backend ADR 0026), and from 0.25.0 archiving them and places for another organization (ADR 0027). From 0.26.0 an organization's postal address is a shared address without `street2`, like an individual's. From 0.27.0 a location is an address an organization added, TMF673 `geographicAddress`, and a place points to one or adds one (ADR 0028). From 0.28.0 a location may be private, owned by an `Individual` (ADR 0029). From 0.29.0 a location is changed and removed (ADR 0030). From 0.30.0 a place is pending when its location changes (ADR 0031). From 0.31.0 an hr administrator adds an organization that belongs to an organization, without an organization number or country of jurisdiction (ADR 0032). From 0.32.0 data quality measures quality rules 213, 215 and 216 as well, and `businessRule` is left out when the rule names none (ADR 0033). From 0.33.0 an organization lists the organizations that belong to it, and an hr administrator changes the name of one or deletes it when nothing is linked to it (ADR 0034). From 0.34.0 the profile lists the organizations where you are hr administrator with the role `hrAdministeredOrganization` (ADR 0035). From 0.35.0 nothing in the API names a tenant, and the error code `organizationHasNoTenant` is `organizationCustomerNotSetUp`. From 0.36.0 activities are TMF713 `work`: listed, added, changed and deleted (ADR 0037). From 0.37.0 an access request is `work` with `workType` `accessRequest`, part of an activity, for one visitor, `pending` when added (ADR 0038). From 0.38.0 the host approves, declines and revokes it with `state` (ADR 0039). From 0.39.0 an activity names its approvers in `relatedParty`, role `approver`: individuals, an organization, or a role in one; none means the host (ADR 0040). From 0.40.0 everyone who belongs to an organization adds its locations, and an activity takes place at places or locations (`@referredType` `GeographicAddress`) (ADR 0041). From 0.41.0 a private person, without an organization, owns a private activity at their private locations, invites and decides alone (ADR 0042). From 0.42.0 an activity names its visitors, and a visitor requests access on arrival, during the activity's period; the host no longer adds access requests (ADR 0043).

The backend implements it in `src/Api/Endpoints`. Change the definition here first, then the
backend and the app.

### Check the definition

```bash
pip install openapi-spec-validator openapi-core
openapi-spec-validator fsa/film-site-access.yaml
```

### Check the backend against it

`tools/check_exchanges.py` checks recorded requests and responses against the definition:
every response's status and body, and the request of every successful exchange. Record the
exchanges by running the backend's tests with a middleware that appends each request and
response to a file as one JSON line (`method`, `path`, `query`, `requestContentType`,
`requestBody`, `status`, `responseContentType`, `responseBody`), then:

```bash
python tools/check_exchanges.py fsa/film-site-access.yaml exchanges.jsonl
```

The recording middleware is not part of the backend, because it would write passwords to
disk. On 2026-11-25 all 357 exchanges from the backend's 250 tests matched the definition,
across every operation except a successful `GET /customer/{id}`, which no test makes.
