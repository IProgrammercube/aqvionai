# Demo notes

Scenarios to show a customer, with what to say. Each one works on its own.

## Scenario 1: The registry password has changed

**The problem:** A company keeps its images in Quay. Someone changes the token, or it expires. The next deployment fails, and with plain Docker you only see `unauthorized` in the terminal.

**How we handle it, in one sentence:** "The app sees that the login was refused, asks for the new one on the same page, and continues the same deployment."

### Prepare

- A server with Docker, and a private image in Quay.
- A second robot account in Quay, only for the demo, so that nothing real breaks. Give it Read permission for the image.
- Save it under Jenkins & Connections, Quay, with the name "Demo".
- Just before the demo, create a new token for this robot account in Quay. The saved one is then out of date. Keep the new token ready, but not visible to the audience.

### Show

| Step | What you do | What the app does | What you say |
|---|---|---|---|
| 1 | Open Docker, Simple Deploy | It says that a login is already saved | "Nobody types passwords each time." |
| 2 | Select the username of "Demo" | It fills in the start of the image | "With several customers, each has its own login." |
| 3 | Enter name, image and port, then Deploy | It stops at "Download the image" and says that Quay did not accept the login | "The reason is in plain words, not a Docker error." |
| 4 | Type a wrong token, then Continue | It asks again and saves nothing | "A wrong token is never stored." |
| 5 | Type the right token, then Continue | The same deployment goes on to the end | "I did not have to start again." |
| 6 | Press Open | The page opens in the browser | "And it is live." |

### If someone asks

| Question | Answer |
|---|---|
| Do running containers stop when the token changes? | No. The login is needed only to download an image. |
| What if an update is refused? | The container that runs now is not touched. |
| Where is the token kept? | Encrypted in our backend, and never shown again. During a deployment it is on the server for a short time, readable only by root. |
| What if no login is saved? | The app asks for one, and can save it after it has worked. |
| Can every user save logins? | No, only admins and sub-admins. Others can enter one for a single deployment. |
| Does Jenkins get the new token too? | Not by itself. Run Configure Jenkins again; the app reminds you. |

## Scenario 2: Clean up stopped containers

**The problem:** Old containers stay on a server, and nobody knows which ones are still needed.

**How we handle it, in one sentence:** "Stopped containers have their own list, and can be deleted one by one or all together, always after a question."

| Step | What you do | What the app does | What you say |
|---|---|---|---|
| 1 | Press Stop on a demo container, and confirm | It moves from Running to Stopped | "You see at once what runs and what does not." |
| 2 | Press Delete | It asks first and says what is deleted and what stays | "Nothing is deleted by accident." |
| 3 | Confirm | The container is gone; its image and its data folder, if it has one, stay | "It can be deployed again at any time." |

With two or more stopped containers, "Delete all stopped" names all of them before it deletes. It never deletes running ones.

**Before the demo:** use only containers made for it. Deleting can't be undone.

## After the demo

- Remove the "Demo" login under Jenkins & Connections, and delete its robot account in Quay.
- Delete the demo containers.
