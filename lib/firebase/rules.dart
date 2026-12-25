/// Pravidlá databázy na skopírovanie. Rovnaké sú pre súkromné použitie aj pre
/// jednu spoločnú databázu firmy: každý číta a mení len svoj čas.
///
/// Kým neexistuje `company`, databáza je súkromná. Vo firemnej sa k svojmu
/// času dostane len člen, ktorého pridal správca. Prvého správcu možno doplniť
/// iba ručne v konzole Firebase, ďalších pridáva správca v appke.
const databaseRules = r'''
{
  "rules": {
    "users": {
      "$uid": {
        ".read": "auth != null && auth.uid === $uid && (!root.child('company').exists() || root.child('members').child(auth.uid).child('active').val() === true || root.child('admins').child(auth.uid).val() === true)",
        ".write": "auth != null && auth.uid === $uid && (!root.child('company').exists() || root.child('members').child(auth.uid).child('active').val() === true || root.child('admins').child(auth.uid).val() === true)",
        "entries": { ".indexOn": ["at"] }
      }
    },
    "admins": {
      ".read": "auth != null && root.child('admins').child(auth.uid).val() === true",
      "$uid": {
        ".read": "auth != null && auth.uid === $uid",
        ".write": "auth != null && auth.uid !== $uid && root.child('admins').child(auth.uid).val() === true",
        ".validate": "newData.val() === true"
      }
    },
    "members": {
      ".read": "auth != null && root.child('admins').child(auth.uid).val() === true",
      ".write": "auth != null && root.child('admins').child(auth.uid).val() === true"
    },
    "company": {
      ".read": "auth != null && (!data.exists() || root.child('members').child(auth.uid).child('active').val() === true || root.child('admins').child(auth.uid).val() === true)",
      ".write": "auth != null && root.child('admins').child(auth.uid).val() === true"
    }
  }
}
''';
