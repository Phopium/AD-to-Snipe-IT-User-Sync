# Import Ecnrypted API key
Write-Output "Getting API key..."
$apiKey = "abc123" # Replace with: Your Super Secret (hopefully encrypted) API key

# API connection
$snipeUrl = "http://YourSnipeServer.com/" # Replace with:
Write-Output "Connecting to $snipeUrl..."
Connect-SnipeitPS -URL $snipeUrl -apikey $apiKey

# Defining variables
Write-Output "Getting list of Snipe IT users..."
$snipeUsers = Get-SnipeitUser -all # Gets all Snipe users
$adFields = @('GivenName','Surname','UserPrincipalName','Title','City','EmailAddress')
$dc = "YourServer.Your.Domain.com" # Replace with: FQDN of your domain controller
$ous = @('Your', 'OUs') # Replace with: array of OU's want to search.
$newUserList = [System.Collections.Generic.List[string]]::new()
$timeStamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$newUserList.Add($timeStamp)

# Build AD user list. May need to nest another foreach loop depending on your AD structure
Write-Output "Getting list of AD users..."
$adUsers = foreach ($ou in $ous) {
    $ouInstance = "OU=$ou,OU=?,OU=?,OU=?,DC=your,DC=domain,DC=com" # Replace with: Your OU structure ("?")
    Get-adUser -server $dc -Filter "Enabled -eq 'True'" -SearchBase $ouInstance -Properties $adFields
}

# Compare AD users with Snipe users (doesn't touch existing Snipe user matches) and create new users 
foreach ($adUser in $adUsers){
    if ($snipeUsers.username -contains $adUser.UserPrincipalName) {
        Write-Output "Existing user - $($adUser.UserPrincipalName)"
    }
    Else {
        $snipeLocationId = Get-SnipeitLocation -search $adUser.City # Get Snipe location (assuming it matches the user's city)
        
        $params = @{
            company_id = 1 # Replace with: Company ID
            location_id = $snipeLocationId.id
            password = "Password123." # Replace with: A better password if needed
            username = $adUser.UserPrincipalName
        }

        # Conditionally add parameters (with backup values) if their values are not null
        if (-not [string]::IsNullOrWhiteSpace($adUser.GivenName)) {
            $params.Add('first_name', $adUser.GivenName)
        }
        else {
            Write-Output "No first name $($adUser.UserPrincipalName)"
            $params.Add('first_name', $adUser.Name)
        }

        if (-not [string]::IsNullOrWhiteSpace($adUser.Surname)) {
            $params.Add('last_Name', $adUser.Surname)
        }
        else {
            Write-Output "No last name $($adUser.UserPrincipalName)"
            $params.Add('last_Name', "User")
        }

        if (-not [string]::IsNullOrWhiteSpace($adUser.EmailAddress)) {
            $params.Add('email', $adUser.EmailAddress)
        }

        if (-not [string]::IsNullOrWhiteSpace($adUser.Title)) {
            $params.Add('jobTitle', $adUser.Title)
        }

        # Create new Snipe user
        try {
            $newUserList.Add($adUser.UserPrincipalName)
            New-SnipeitUser @params
        }
        catch {
            Write-Warning $_.Ecxeption.Message
        }
    }
}

# Log new users created
$newUserList | Out-File -FilePath C:\temp\NewSnipeUserLog.txt -Append