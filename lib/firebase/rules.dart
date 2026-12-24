/// Pravidlá databázy na skopírovanie. Rovnaké sú pre súkromné použitie aj pre
/// jednu spoločnú databázu firmy: každý číta a mení len svoj čas.
/// `admins` sa dopĺňa iba ručne v konzole Firebase, `company` je pripravené
/// na firemné nastavenia.
const databaseRules = r'''
{
  "rules": {
    "users": {
      "$uid": {
        ".read": "auth != null && auth.uid === $uid",
        ".write": "auth != null && auth.uid === $uid",
        "entries": { ".indexOn": ["at"] }
      }
    },
    "admins": {
      "$uid": { ".read": "auth != null && auth.uid === $uid" }
    },
    "company": {
      ".read": "auth != null",
      ".write": "auth != null && root.child('admins').child(auth.uid).val() === true"
    }
  }
}
''';
