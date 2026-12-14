---
name: aws-access
description: AWS account and region for a repo, read from worktrees/aws.txt, and how to run AWS commands with aws-vault. Use before any command that needs AWS credentials.
---

Each repo names its AWS profile and region in `<repo>/worktrees/aws.txt`:

```
profile=<aws-vault profile name>
region=<aws region, e.g. us-east-2>
```

1. **Read `aws.txt`.** When the file is missing, ask the user for the profile and region, and offer to create it. Done when you hold both values.
2. **Run the command** through aws-vault. The profile's own region may differ from `region`, so set the region inside the session:

   ```sh
   aws-vault exec <profile> -- env AWS_REGION=<region> AWS_DEFAULT_REGION=<region> <command>
   ```

   `aws-vault list | grep <name>` finds a profile; the config holds thousands.
3. **Expired credentials:** the `default` profile signs in with Google (`gcloud auth login` opens a browser). When a command reports expired or missing credentials, ask the user to sign in, wait for their confirmation, then retry.
