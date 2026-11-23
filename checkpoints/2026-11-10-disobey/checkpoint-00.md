We are going to move all the slave YAML actions that do not result in changed stage, just a new punishment reason out of the YAML actions into a single JEV call. It it will ask 'Does the last dialogue or narration of the slave's actions imply the slave did any of the following:'? A single sentence for each type of punishment reason with a final 'No, the slave did not.'

Review '../PAH Dairy of Mine' to make sure that SKSE/Plugins/SkryimNet_DOM/punishement_reason.json is up to date.
If you don't find something about failing to reason to punish related to a failure to use 'master/mistress' in PAH Diary of Mine, add 'failed to use superior's title' with reason '"being disrespectful'


during last stage show which key to press to change the option:

example `stop having sex` is default 
```
  Stop having sex 
+ Cuddle after sex 
  Start vaginal sex 
  Start oral sex 
  Start anal sex 
```

example `Start vaginal sex` is default 
```
  Stop having sex 
- Cuddle after sex 
  Start vaginal sex 
+ Start oral sex 
  Start anal sex 
```