# Study notes: Jenkins & Connections

What each part is, what it is used for, and how to set it up. Never write a real password or token in this file.

## The big picture

```
Git  ->  Jenkins  ->  Quay / Docker registry  ->  Server
(code)   (builds)     (stores images)             (runs the app)
                 ->  JFrog (stores build files)
```

1. A developer saves code in **Git**.
2. **Jenkins** fetches the code, then builds and tests it.
3. Jenkins stores the result: container images in **Quay** or a **Docker registry**, other build files in **JFrog**.
4. The server downloads the finished image and runs it.

Jenkins needs a login for each of these places. That is what the page **Jenkins & Connections** is for.

## Important words

| Word | Meaning | Used for |
|---|---|---|
| Git | Keeps the code and its history | GitHub, GitLab, Bitbucket |
| Repository | One project's place for code or images | `testgit` for code, `aqvion-test` for images |
| Branch | One line of work in the code | Usually `main` |
| Jenkins | A program that builds, tests and delivers software by itself | Saves doing it by hand each time |
| Container image | A packed app with everything it needs | Runs the same way on every server |
| Registry | A store for container images | Quay, Docker Hub |
| Artifact | A file that comes out of a build | A `.jar` or `.zip`, stored in JFrog |
| Token | A long secret text used instead of a password | Can be limited, can expire, can be deleted |
| Robot account | A separate login for a program, not a person | Jenkins logs in to Quay with it |

## Why a robot account and not my own password?

- Jenkins never knows your own password.
- The robot can be limited to certain repositories.
- If its token leaks, you delete only the robot. Your own login stays the same.
- If a person leaves the company, the robot keeps working.

## Quay: create a robot account

1. Log in to quay.io and open your account page.
2. Click the **robot icon** on the left, then **+ Create Robot Account**.
3. In the box "Provide a name for your new robot account", type only `jenkins`.
4. Click **Create robot account**. Skip the question about repositories if you have none yet.
5. Click the new name in the list and copy the token.

Quay puts your account name in front: `my-company` and `jenkins` become `my-company+jenkins`.

| Field in the app | Enter |
|---|---|
| Quay address | `quay.io` |
| Organisation or username | Your Quay account name |
| Robot account | `account-name+jenkins` |
| Robot token | The token of the robot |

To let Jenkins push images later, give the robot **Write** permission on the repository.

## Git: create a token at GitHub

1. Open Settings, Developer settings, Personal access tokens, Fine-grained tokens.
2. Choose only the repository you need, and a short expiry.
3. Set the permission **Contents** to **Read-only**.

Used for: Jenkins fetches the code.

## Docker registry: create a token at Docker Hub

1. Open the account settings and look for personal access tokens.
2. Create one with the permission to read and write.

Used for: Jenkins stores container images. You need this **or** Quay; both is possible.

## JFrog: create a token

1. Use your own JFrog address, such as `https://my-company.jfrog.io`. The public demo is read-only.
2. Create a repository, a user for Jenkins, and an access token for that user.

Used for: Jenkins stores build files.

## What the messages of Test connection mean

| Message | Usual reason |
|---|---|
| Connected | The login works. For Quay and Docker, this does not prove that pushing is allowed |
| The login was not accepted | The token is wrong or has expired, or the robot account does not exist yet |
| The robot account belongs to someone else | The part before the `+` differs from the organisation or username |
| No branch with that name | The name of the branch is wrong |
| The repository was not found | The name is wrong, or the token has no access to it |

The green tick in the menu means **saved**, not tested.

## Safety rules

- Enter a token only in the app, never in a chat, a screenshot or this file.
- Give each token only the rights it needs, and an expiry date where possible.
- If a token was seen by someone else, delete it and create a new one.

## Check yourself

1. Why does Jenkins get a robot account instead of your password?
2. What is the difference between Git and a registry?
3. Quay says the login was not accepted. What do you check first?

<details><summary>Answers</summary>

1. It can be limited and deleted without touching your own login.
2. Git stores the code; a registry stores the finished container images.
3. Whether the robot account exists, then whether it is the robot's own token.

</details>
