# update-go-action

Action for updating go version within the `README`, CI, `go.mod`, and `go.work` files in a repository.

The rules for how the go versions should be replaced can be found in the `rules.json` file, this is also where you will add new rules.

When a rule sets `go_mod_tidy: true`, the action runs `go mod tidy` for matched `go.mod` files and `go work sync` for matched `go.work` files after all module tidies have finished.

To use the tool:

 ```yaml
    uses: Arm-Debug/update-go-action@TAG
      with:
        # This is the dockerfile where the go version shall be extracted
        dockerfile: Dockerfile
        # This is the branch to run the action against. It defaults to the current branch
        branch: ${{ github.ref_name }}
        # This is the message for the commit, it will be in the form of `:sparkles: Automatic changes -> MESSAGE`
        message: '"update go version in files"'
        # A path to a rules file. If left blank then the rules.json file in the action directory will be used
        rules: ''
        # The directory to run the action from
        base-dir: .
        # Don't commit changes. This is used for running tests.
        no-commit: false
```

Note: Make sure to use the most recent tag for the `uses: Arm-Debug/update-go-action@TAG` part of the action.
