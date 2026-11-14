user is offering new prompts.  
'''
i poked around in the new prompts and made some tweaks and i thought that maybe you want to take a look at them. i added some more personality tiers to make progression more gradual and less jarring in addition to moving them from dom_instructions over to dom_personality. i also tweaked some other descriptions here and there in other files. 

i had one idea that i found interesting, but i have no idea how to implement. I added three "top" tiers to replace the single "devoted" tier, i found that devoted was used in other plugins and wanted to avoid prompt confusion in addition to the idea that a single final top state seemed boring. 

right now, in the suggested edits, the top tiers are simply priority gated, 
if in_love and trained-> CONSECRATED VESSEL 
else if is_devoted and trained-> STEADFAST SENTINEL
else if loyal and trained-> ADORING RELIC
'''
You will find them in prompts subdirectory
compare to our current prompts
ask questions
make suggestions
create next checkpoint