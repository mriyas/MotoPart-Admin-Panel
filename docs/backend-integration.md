# Backend integration requirements

The OpenAPI document describes the v2 contract consumed by this Flutter client, not APIs already present in the legacy backend. All routes below are relative to `/api/v1/admin`.

## Session and CSRF

1. GET `/auth/me` returns `{username, role}` for a valid session, or HTTP 401. Roles are `ADMIN` and `MODERATOR`.
2. Before the first mutation, GET `/auth/csrf` returns `{token}`. Permit this pre-login, associate it with the browser session and prevent caching. Mutations send the exact token as `X-CSRF-TOKEN`.
3. POST `/auth/login` accepts `{username,password}`. Validate only on the server, rotate session identity, and set a Secure HttpOnly session cookie. Return 200 or 204. The app then calls `/auth/me` and fetches a fresh CSRF token before the next mutation.
4. POST `/auth/logout` revokes the session, and POST `/auth/change-password` accepts `{currentPassword,newPassword}`, revoking all affected sessions. Return 204. The frontend clears identity and requests sign in after a password change.

Use Spring Security, an adaptive password hash, login throttling, generic credential errors, explicit role checks, CSRF validation, idle/absolute session limits and a safe admin bootstrap procedure without public registration. The app stores no auth secret in localStorage, preferences or application assets. Its frontend role guards are usability controls; the backend is responsible for authorization.

Same-origin deployment is preferred. For cross-origin local development allow the exact Flutter origin, credentialed requests, preflight methods and `X-CSRF-TOKEN` header; do not combine wildcard CORS with credentials. Keep cookie domain, SameSite, Secure and HTTPS behavior consistent with deployment. Do not cache session/auth/admin responses in CDNs.

## Records and mutations

List responses are `{items: [...], total: number}` with zero-based `page` and `size`. `total` counts filtered records. Default list size is 10, advertisement cards use 9, parent selectors fetch pages of 100. Apply stable sort order plus ID. Decode IDs as strings. Query values are URL encoded.

Every editable record has integer `version`. PUT/PATCH/DELETE bodies send that version. Reject stale versions with HTTP 409 and `{message}`; increment on success. Validation failures use 400 or 422, unauthenticated requests 401, forbidden requests 403 and missing records 404. New endpoints return plain JSON with conventional 2xx statuses; the old nested response envelope is deliberately not consumed.

Catalog collections: `vehicle-types`, `makes`, `models`, `years`, `series`, `parts`, `subparts`. Support GET lists, POST create, PUT `/{id}` replace editable fields, PATCH `/{id}` for active state. Records contain `id,nameEn,nameAr,active,sortOrder,version,imageUrl` and parent IDs as applicable. Numeric years are represented through the localized name fields in the client contract; validate/map to the existing numeric domain on the server.

The initial client editor uses vehicle type → make → model → year → optional series → part → subpart context. Parent keys are `vehicleTypeId,makeId,modelId,yearId,seriesId,partId`. Changing a parent clears downstream selections. Lists accept those filters and `active` plus `search`. A null `seriesId` is intentional for parts without a series. Validate relationships and uniqueness server-side, and map fitment/applicability tables without duplicating global parts unnecessarily. Existing posts retain referenced labels and IDs. Check dependent records when deactivating, returning a useful message on conflicts. Publish catalog revision/tombstones in the same transaction as edits for the later mobile sync service.

Advertisements contain `id,nameEn,nameAr,textEn,textAr,clickUrl,objectKey,imageUrl,active,sortOrder,version`. Create/update bodies send a permanent object key; server resolves an authorized delivery URL into `imageUrl` when reading. Do not save expiring signed delivery URLs as permanent identity. Validate outbound HTTP/HTTPS URLs and media ownership. DELETE soft-deletes and excludes the ad from admin collection totals and public results. PATCH changes activation. Do not expose deleted ad images through public APIs.

Posts are moderated, not created through this UI. Return all displayed detail fields defined in OpenAPI, with money as a decimal string and image delivery URLs in `images`. Lists accept `search,status,sellBuy,vehicleTypeId,city,dateFrom,dateTo`; dates are inclusive ISO calendar dates interpreted in the product timezone chosen by the backend. GET `/{id}` is an authorized admin detail endpoint. PATCH `/{id}/status` accepts `{status,reason,version}` and records actor, reason, previous/new state and timestamp. Moderators can access post endpoints; catalog/ads/settings/dashboard require ADMIN. The backend must validate transitions and prevent reactivation of DELETED records.

The public marketplace must independently filter ENABLED/nondeleted posts on every list, search and detail route. Never rely on this admin's visibility controls or client-submitted status to implement public access. Retire the legacy shared-token privileged bypass, spoofable user headers, exposed user listings and destructive clear-data routes as part of backend rollout.

Settings GET/PUT use `{autoApproval,version}`. Setting changes apply to future posts only. Return the persisted settings after PUT; the app updates its switch only after success.

Dashboard returns `totalPosts,pendingPosts,enabledPosts,activeAds,catalogRecords,recentPosts,recentActivity`. Activity items contain `id,action,actor,createdAt`. Use bounded, authorized server queries; counts must not be generated on the client from a partial page.

## Media and S3

POST `/media` accepts multipart field `file` plus a `contentType` hint. Return `{objectKey,url}` only after durable upload. The frontend currently permits JPEG, PNG and WebP up to 10 MB; validate actual file bytes and decoded dimensions on the server, not just extension or the client hint. Authenticate/authorize the upload and generate safe unique keys and thumbnails.

Implement local development and S3 production storage adapters. Bucket, region, prefix, IAM role and signed delivery policy are backend configuration supplied later. Browser code must never contain AWS credentials. The app uploads via the backend, so S3 CORS is unnecessary for this upload strategy; image delivery still needs a browser-compatible policy. Expired read URLs can be renewed by reloading the advertisement/post detail. Clean abandoned uploads with a backend lifecycle job, and preserve objects still referenced elsewhere. Publication must reject missing/unowned media. The four-image limit applies to newly submitted/updated marketplace posts and must be enforced in the user backend; legacy posts with additional images remain readable here.

## Remaining full-product migration

The new admin has no Firebase imports, SDK initialization or calls. Existing mobile code still needs its independent migration from Firestore user/chat data, Firebase Storage, Realtime Database settings and FCM. Define PostgreSQL conversations/participants/messages, authenticated history and events, idempotent sends and reconnection catch-up; choose and validate non-Firebase background push separately. Reconcile IDs, timestamps and media before cutover. Reset old plaintext admin credentials rather than importing them as passwords. Back up and rehearse rollback. No live data migration or production infrastructure change was performed by this frontend implementation.
