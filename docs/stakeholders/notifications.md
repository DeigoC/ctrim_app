# Notifications

How the app reaches people with updates — and how they stay in control. Further **web push** and notification improvements are actively planned — see [Roadmap](roadmap.md).

Terms such as **interest**, **bookmark**, **broadcast**, and **post tag**: [Key concepts](key-concepts.md).

## For members

From Personal → **Settings → Push Notifications**, someone can:

- See whether **this device** is ready to receive alerts  
- Re-register the device if something looks wrong  
- Send a **test** notification to this device only  
- Turn **location** alerts on or off — for example **All Belfast updates**, **All Portadown updates**, or **All North Coast updates** (the exact list follows your church’s configured locations)  

Your profile location is shown first; other sites appear under **Other locations** when the app offers them.

Two other ways to stay close to a **specific post**:

| Action | Effect |
|--------|--------|
| **Interest** (“follow updates”) | Shows on the post; organisers can see who is interested |
| **Bookmark** | Keeps the post on your shortlist; **update logs** when organisers save changes can notify bookmarkers |

Location switches and per-post interest/bookmarks work together — turning off **All Belfast updates** does not stop alerts for posts you **bookmarked**. See [Events & bulletin](events-and-bulletin.md).

## For organisers

When creating or editing a post, organisers can:

- Turn on **Notify Broadcast** to send a push when the post is published (or use **Send Broadcast** later on an existing post)  
- Choose the audience: people who opted into **All {location} updates** for that post’s location (for example All Belfast updates)  
- Optionally notify people already **scheduled on roles** for that post  

**Post Tags** help members **browse and filter** the bulletin (for example Sunday Worship or Midweek). They do **not** control who receives push notifications anymore — broadcasts go to the location audience only.

**Templates** can set a **default broadcast audience** for new posts (see [Events & bulletin](events-and-bulletin.md) → Templates). The default follows the template’s **location** on the Schedule tab.

Saving edits with an **update log** can notify people who **bookmarked** that post (separate from a full broadcast).

## For area admins

From Personal → **Admin Tools → Scheduled Notifications**, an area admin can keep a list of reminders that go out on their own.

Each reminder watches **one post tag at one location** (for example Sunday Worship in Belfast). When a post with that tag is coming up, it is sent to people who turned on **All {location} updates** for that site — including **web app** users on that location switch, not only native apps. The notification shows that post’s title and subtitle.

A reminder can go out:

- the day before, at a time you choose
- the morning of the event, at a time you choose
- a set number of hours before the start

The list shows the next matching post, when it will send, and whether the last send worked. **Send test to me** delivers that next post’s reminder to this device only. It does not notify the location, and it does not count as the real send. **Send a live check to me** waits for the next automatic send time, then delivers that same reminder only to the admin who asked. The page shows when that send will run, then whether it was sent or failed. A live check does not notify the location, and it does not count as the real send. A reminder can be turned off or deleted. If the morning time is later than that post’s start, that post is skipped.

## Web first

The **web app** is the current focus, so getting notifications working reliably in the browser (“This device”) matters most right now. See [Platforms](platforms.md).

When a notification arrives on this device, tapping it (or **View post** / **View page** / **View survey** / **View journal** in the in-app banner) opens the related post, teaching page, survey, or today’s Devotionals journal. Post and teaching-page links work for guests as well as signed-in members. A survey or journal notification asks a guest to sign in, then opens that page. A Devotionals reminder never includes journal notes, and it is not sent if that person has already submitted today. The journal lives on the **Devotionals** tab.

A cell-group leader can notify the people on a survey when it is saved, including when they let people submit again or let people on the survey read submitted answers, and can remind those who have not submitted. When someone submits, the listed leaders of that survey can get a notification that names who submitted and the survey title. Tapping that notice opens the replies page, even if that leader is also answering the survey. The notification never includes anyone’s answers. See [Cell groups](cell-groups.md) and [Personal](personal.md).

After sign-in or creating an account on the web, the app shows a short in-app explanation (**Stay in the loop**) before the browser’s Allow prompt, and points people to **Personal → Settings → Push Notifications** to fine-tune later. Choosing **Not now** skips the browser prompt for that session pattern until they enable from Personal.

## Related pages

- [Key concepts](key-concepts.md)  
- [Personal](personal.md)  
- [Devotionals](devotionals.md)  
- [Events & bulletin](events-and-bulletin.md)  
- [Roadmap](roadmap.md)
