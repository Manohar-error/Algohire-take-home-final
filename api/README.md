# API collection

`collection.json` is a Postman v2.1 collection for https://restful-booker.herokuapp.com. `environment.json` holds the base URL and **blank** username and password.

| Folder | Requests | Needs credentials |
|---|---|---|
| 1 Chained flow | 8: token, create, read, PUT, PATCH, DELETE, confirm 404, confirm not listed | Yes |
| 2 Negative and edge | 16 | No |
| 3 Auth and permissions | 10 | No (A09 uses the token from folder 1 if it ran first) |

Some tests are written to the documented or reasonable behaviour and **fail on purpose**. Each failing test is a reported defect (BUG-08 to BUG-11 in the report), so the collection doubles as a check for the fixes.

## Running

In Postman: import both files, put the username and password into the environment's *current value* only (never the initial value, so they are not saved or shared), run folder by folder.

With Newman, credentials come from the shell and are never written to disk:

```bash
cd ../automation
RB_USERNAME=<user> RB_PASSWORD=<pass> npm run test:api                       # chained flow
npx newman run ../api/collection.json -e ../api/environment.json \
  --folder "2 Negative and edge" --folder "3 Auth and permissions"          # no credentials
```

Every run creates its own data (unique names, random dates a year or more ahead), so it does not depend on what other testers left behind and does not collide with them.
