---
layout: post
tags: [windows, cloning]
---
# Cloning Windows Installation with Clonezilla

## What happened?
First I must apologise for the lack of screenshots, this post is written as a post-mortem than a pre-planned experiment.

So I was tasked to replace an allegedly faulty Kingston SATA SSD (don't remember the exact model, but the TBW was really awful for a 480GB drive) from a desktop with a more reliable drive of some sort. After sifting through the hyperinflated SSD market, I replaced it with a 250GB WD SN770.

## OS migration
Migrating proprietary OS from one partition to another has always been a pain, especially when the partition size of the new drive is smaller. But Windows takes the crown for being the biggest PITA of them all. Simply copying the partition over resulted in some boot error where Windows complained that `boot.efi` went missing. Luckily some folks have already written a great guide on what to do with it: <https://www.desktopmasters.com/technical-docs/software/clonezilla/cloning-from-a-large-windows-drive-to-a-smaller-drive/#1527923048654-975f15a0-5bcc>

However, the built-in Disk Management couldn't fully shrink the partition due to the infamous "unmovable files", so I used GParted by booting [SystemRescue](https://www.system-rescue.org/) instead: <https://superuser.com/a/484404>

## Aftermath: is the old drive really dead?
After the successful migration, I tried performing an ATA secure erase by following [this guide whose name is an unfortunate coincidence](https://grok.lsu.edu/Article.aspx?articleid=16716), hoping that the drive only just needed a reset. At least it looked like it worked – `badblocks` didn't return any errors, and the reserve block count didn't decrease either...