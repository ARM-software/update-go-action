- name: Set access to private repositories
        run: bash ./scripts/setup_github.sh
        env:
          GIT_TOKEN: ${{ secrets.GIT_SECRET }}