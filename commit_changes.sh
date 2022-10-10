#!/bin/bash
# Copyright (C) 2021 Arm Ltd. All rights reserved.
#
# The aim of this script is to commit changes from a specific branch to github

# Getting the branch name from arguments
branch_name=$1

git config user.email "monty-bot@arm.com"
git config user.name "monty-bot"

# Getting the latest changes from the remote repository in case some happened.
echo "Updating branch [${branch_name}]"
if ! git checkout ${branch_name} ; then
    git checkout -b ${branch_name}
fi

git status

if git branch --set-upstream-to origin/${branch_name} ; then
    git pull
    git status
fi

echo "Committing changes"
for object in "$2" ; do
    echo $object
    git add $object
done

git status

# To ensure the next commit does not trigger a build.
if git commit -m ":sparkles: Automatic changes -> $3" ; then
    git push -f --set-upstream origin ${branch_name}
fi