# wide-env-command

Purpose
- A small utility to collect CVM (controller VM) IP addresses from one or more Prism Central (PC) endpoints, then SSH to each CVM and run a provided command.

How it works
- For each Prism Central listed (either via `-s` direct list or `-l` file), the script queries the Prism Central API to enumerate clusters and their CVMs.
- Found CVM IPs are written to `/tmp/hosts` and then the script SSHs to each IP and executes the specified command.

Requirements
- `bash` (POSIX-compatible; macOS default bash works after removing bash-4-only `mapfile` usage)
- `curl`, `jq`, and `ssh` available in PATH

Important SSH key setup
- The script assumes the SSH key for the `nutanix` user is already installed on each cluster. Configure this in Prism Element -> Settings -> Cluster Lockdown -> + Add new key.

Usage
- From a file (default `pc_list.txt`):

  ./wide_env_command.sh -u api_user -p api_password -l pc_list.txt -c "uptime"

- Direct comma-separated list of Prism Centrals (overrides `-l`):

  ./wide_env_command.sh -u api_user -p api_password -s "pc1.example.com,pc2.example.com" -c "df -h"

Options
- `-u | --user` : Prism username
- `-p | --password` : Prism password
- `-c | --command` : Command to execute on each CVM
- `-i | --identity` : SSH identity file (optional)
- `-s | --servers` : Comma-separated list of PC FQDNs (overrides `-l`)
- `-l | --list` : Path to PC list file (default: `pc_list.txt`)

Danger / Warning
- This project is potentially very dangerous. The provided command will be executed on ALL CVMs discovered across the specified Prism Centrals.
- A single mistake in the command may be catastrophic. The script shows a confirmation prompt which you must explicitly answer `YES` to proceed.

Safety recommendations
- Test against a single target or a small subset first.
- Run harmless commands like `echo hello` or `uptime` to validate connectivity and key configuration.
- Keep regular backups and follow change control practices when running commands at scale.

Files
- Script: [wide_env_command.sh](wide_env_command.sh)
- Default PC list: `pc_list.txt`


License
- No license specified. Use at your own risk.

Disclaimer
- THIS SCRIPT IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, OR NONINFRINGEMENT. THE AUTHOR SHALL NOT BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL OR PUNITIVE DAMAGES, OR ANY LOSS OF PROFITS, REVENUE, DATA, OR BUSINESS INTERRUPTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OF OR INABILITY TO USE THIS SCRIPT, EVEN IF THE AUTHOR HAS BEEN ADVISED OF THE POSSIBILITY OF SUCH DAMAGES.
- The user is solely responsible for reviewing, testing, and verifying the script's behavior in their environment before execution. It is the user's responsibility to obtain any necessary approvals, create backups, and take any other precautions appropriate to their environment. By using this script, the user assumes all risk and agrees to indemnify, defend, and hold harmless the author from and against any and all claims, liabilities, losses, damages, costs and expenses (including attorneys' fees) arising out of or relating to the use or misuse of the script.


# wide-env-command
