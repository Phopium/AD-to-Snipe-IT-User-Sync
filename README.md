# AD-to-Snipe-IT-User-Sync
The goal of this script is to replicate some of the function of LDAP integration without needing anything more than read permissions to Active Directory. It pulls a user list from AD, pulls one from Snipe, then compares them. Any AD user that doesn’t have a matching Snipe entry will have a Snipe entry created.
