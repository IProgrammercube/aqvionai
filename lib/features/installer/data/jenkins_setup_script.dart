import 'dart:convert';

import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart' show shellQuote;
import 'package:aqvionai/features/installer/data/install_scripts.dart';
import 'package:aqvionai/features/installer/model/jenkins_setup.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

/// What the setup and usual jobs need. Jenkins adds what these need in turn.
const _plugins = [
  'git', 'workflow-aggregator', 'credentials-binding', 'docker-workflow', //
  'pipeline-graph-view',
];

const _port = 'port';
const _file = 'aqvion-setup';

/// Sets up the Jenkins that runs as a service on the server. It works through
/// scripts that Jenkins runs when it starts, so no password of it is needed.
/// Existing users, jobs and plugins stay. Can be run again.
///
/// The script holds the passwords and tokens. They go to Jenkins in a file
/// that only its own user can read, and which it deletes when reading it.
InstallScript jenkinsSetupScript(JenkinsSetup setup, ServerInfo info) {
  final user = setup.user;
  final repository = setup.repository;
  return joinSteps(info.family!, [
    _checkJenkins(user?.port),
    if (repository != null)
      (
        'Prepare Git',
        '''
if ! command -v git >/dev/null; then
  ${info.family == LinuxFamily.debian ? 'pkg update\n  pkg install --no-remove git' : 'pkg install git'}
fi
git --version
''',
      ),
    (
      'Install plugins',
      '''
missing=
for name in ${_plugins.join(' ')}; do
  if ! as_jenkins test -e "\$home/plugins/\$name.jpi" && ! as_jenkins test -e "\$home/plugins/\$name.hpi"; then missing="\$missing \$name"; fi
done
if [ -z "\$missing" ]; then
  echo "All are there already"
else
  echo "Jenkins downloads:\$missing, and what they need"
  write init.groovy.d/$_file.groovy <<'END'
$_installPlugins
END
  run_in_jenkins
fi
''',
    ),
    (
      'Set up Jenkins',
      '''
write $_file.json <<'END'
${jsonEncode({
            'url': '${Uri(scheme: 'http', host: setup.host, port: user?.port ?? jenkinsPort, path: '/')}',
            'user': user == null
                ? null
                : {
                    'name': user.name,
                    'email': user.email,
                    'password': user.password,
                    'replace': user.replacesPassword,
                  },
            'logins': [
              for (final login in setup.logins)
                {
                  'id': login.id,
                  'label': login.label,
                  'username': login.username,
                  'secret': login.secret,
                },
            ],
            'variables': setup.variables,
            'job': repository == null
                ? null
                : {
                    'name': _jobName(repository.address),
                    'address': repository.address,
                    'branch': repository.branch,
                    'login': repository.login,
                  },
          })}
END
write init.groovy.d/$_file.groovy <<'END'
$_configure
END
run_in_jenkins
''',
    ),
    _checkSignIn(setup.host, user?.name, user?.password),
  ]);
}

/// Gives an existing user of this Jenkins a new password, and nothing else.
InstallScript jenkinsPasswordScript(
        String host, String name, String password, ServerInfo info) =>
    joinSteps(info.family!, [
      _checkJenkins(null),
      (
        'Set the new password',
        '''
write $_file.json <<'END'
${jsonEncode({'name': name, 'password': password})}
END
write init.groovy.d/$_file.groovy <<'END'
$_setPassword
END
run_in_jenkins
''',
      ),
      _checkSignIn(host, name, password),
    ]);

/// Finds Jenkins and prepares what the later steps use. Without a [port], it
/// stays as it is.
(String, String) _checkJenkins(int? port) => (
      'Check Jenkins',
      '''
systemctl cat jenkins >/dev/null 2>&1 || stop "Jenkins is not installed on this server. Install it in the Package Installer first."
value() { systemctl show jenkins -p "\$1" | sed 's/^[^=]*=//'; }
setting() { value Environment | tr ' ' '\\n' | sed -n "s/^\$1=//p" | tail -1; }
owner=\$(value User); home=\$(setting JENKINS_HOME); usual=\$(setting JENKINS_PORT)
owner=\${owner:-jenkins}; home=\${home:-/var/lib/jenkins}; usual=\${usual:-$jenkinsPort}
$_port=${port ?? r'$usual'}
as_jenkins() { runuser -u "\$owner" -- "\$@"; }
as_jenkins test -w "\$home" || stop "The folder of Jenkins, \$home, was not found."
if [ "\$$_port" != "\$usual" ] && command -v ss >/dev/null && ss -ltn | awk '{ print \$4 }' | grep -q ":\$$_port\\\$"; then
  stop "Another program already uses port \$$_port. Choose another port for Jenkins."
fi
clean() { as_jenkins rm -f "\$home/$_file.json" "\$home/$_file.result" "\$home/init.groovy.d/$_file.groovy"; }
# Whatever happens, no password or token stays behind.
trap clean EXIT
clean
as_jenkins mkdir -p "\$home/init.groovy.d"
write() { as_jenkins sh -c 'umask 077; cat > "\$1"' sh "\$home/\$1"; }
# Starts Jenkins with the script and shows what it says.
run_in_jenkins() {
  as_jenkins rm -f "\$home/$_file.result"
  if ! systemctl restart jenkins; then
    journalctl -u jenkins -n 25 --no-pager
    stop "Jenkins did not start again. See the lines above."
  fi
  n=0
  until as_jenkins test -s "\$home/$_file.result"; do
    n=\$((n+1))
    # It has already started, so the script has run or never will.
    if [ \$n -ge 15 ]; then
      journalctl -u jenkins -n 1000 --no-pager | grep -E 'SEVERE|WARNING|or higher required|Failed to load' | head -20 || true
      stop "Jenkins started, but did not carry out the setup. See the lines above."
    fi
    sleep 2
  done
  as_jenkins cat "\$home/$_file.result" | sed -e 's/^problem|/$problemMarker/' -e 's/^result|/$resultMarker/'
  if as_jenkins grep -q '^problem|' "\$home/$_file.result"; then exit 1; fi
}
mkdir -p $jenkinsSettings
cat > $jenkinsSettings/$_file.conf <<END
[Service]
Environment="JENKINS_PORT=\$$_port"
TimeoutStartSec=15min
END
systemctl daemon-reload
echo "Jenkins is in \$home and uses port \$$_port"
''',
    );

/// Tries the login if this job has set the password.
(String, String) _checkSignIn(String host, String? name, String? password) =>
    (
      'Check the sign-in',
      '''
n=0
until code=\$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:\$$_port/login") && [ "\$code" = 200 ]; do
  n=\$((n+1))
  [ \$n -lt 60 ] || stop "Jenkins runs, but does not answer on port \$$_port."
  sleep 2
done
${name == null || password == null ? '' : '''
if as_jenkins grep -q '^password set' "\$home/$_file.result"; then
  code=\$(curl -s -o /dev/null -w '%{http_code}' -K - "http://127.0.0.1:\$$_port/api/json" <<'END'
user = ${jsonEncode('$name:$password')}
END
)
  [ "\$code" = 200 ] || stop "Jenkins does not accept the new login (\$code)."
  echo "The new login works"
fi
'''}
echo "Jenkins answers on port \$$_port"
echo "${resultMarker}Open Jenkins in your browser|"${shellQuote('${Uri(scheme: 'http', host: host)}')}":\$$_port"
if systemctl is-active --quiet firewalld 2>/dev/null; then
  echo "${resultMarker}This server has its own firewall. Open the port with|sudo firewall-cmd --permanent --add-port=\$$_port/tcp && sudo firewall-cmd --reload"
fi
''',
    );

/// The last part of the address, such as `shop`.
String _jobName(String address) {
  final parts = Uri.parse(address).pathSegments.where((p) => p.isNotEmpty);
  final name = (parts.lastOrNull ?? '')
      .replaceFirst(RegExp(r'\.git$'), '')
      .replaceAll(RegExp('[^A-Za-z0-9._-]'), '-');
  return RegExp(r'^\.*$').hasMatch(name) ? 'first-job' : name;
}

/// Jenkins checks the signature and checksum of what it downloads.
final _installPlugins = '''
import jenkins.model.Jenkins
import hudson.model.UpdateCenter

def lines = []
try {
  def jenkins = Jenkins.get()
  def center = jenkins.updateCenter
  center.updateAllSites()
  def missing = '${_plugins.join(' ')}'.split(' ').findAll { jenkins.pluginManager.getPlugin(it) == null }
  def plugins = missing.collect { name ->
    def plugin = center.getPlugin(name)
    if (plugin == null) {
      throw new IllegalStateException("Jenkins could not find the plugin \$name. Check that the server can reach updates.jenkins.io.")
    }
    if (plugin.isForNewerHudson() || plugin.isNeededDependenciesForNewerJenkins()) {
      throw new IllegalStateException("Jenkins \${Jenkins.VERSION} is too old for the plugins that it needs. Update Jenkins first.")
    }
    plugin
  }
  // Only now, so that nothing is changed if one does not fit.
  plugins.each { it.deploy(false).get() }
  def failed = center.jobs.findAll {
    it instanceof UpdateCenter.DownloadJob && it.status instanceof UpdateCenter.DownloadJob.Failure
  }
  if (failed) {
    throw new IllegalStateException('Jenkins could not download ' + failed.collect { it.name }.unique().join(', ') + '. Try again.')
  }
  lines << 'Downloaded ' + center.jobs.count { it instanceof UpdateCenter.InstallationJob } + ' plugins'
} catch (Throwable e) {
  lines = ['problem|' + (e.message ?: e.toString()).readLines().first()]
}
$_report
''';

/// Renamed at the end, so that it is never read half written.
const _report = '''
def part = new File(Jenkins.get().rootDir, '$_file.part')
part.setText(lines.join('\\n') + '\\n', 'UTF-8')
java.nio.file.Files.move(part.toPath(), new File(Jenkins.get().rootDir, '$_file.result').toPath(),
    java.nio.file.StandardCopyOption.REPLACE_EXISTING)
''';

const _configure = r'''
import com.cloudbees.plugins.credentials.CredentialsScope
import com.cloudbees.plugins.credentials.SystemCredentialsProvider
import com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl
import hudson.model.User
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy
import hudson.security.HudsonPrivateSecurityRealm
import hudson.slaves.EnvironmentVariablesNodeProperty
import jenkins.install.InstallState
import jenkins.model.Jenkins
import jenkins.model.JenkinsLocationConfiguration
import org.jenkinsci.plugins.workflow.cps.CpsFlowDefinition
import org.jenkinsci.plugins.workflow.job.WorkflowJob

def lines = []
try {
  def jenkins = Jenkins.get()
  def file = new File(jenkins.rootDir, 'aqvion-setup.json')
  def setup
  try {
    setup = new groovy.json.JsonSlurperClassic().parseText(file.getText('UTF-8'))
  } finally {
    file.delete()
  }
  // Nobody has finished the page that asks for the first password yet.
  def isNew = !jenkins.installState.isSetupComplete()

  if (setup.user) {
    if (isNew && !(jenkins.securityRealm instanceof HudsonPrivateSecurityRealm)) {
      jenkins.securityRealm = new HudsonPrivateSecurityRealm(false, false, null)
    }
    def realm = jenkins.securityRealm
    if (realm instanceof HudsonPrivateSecurityRealm) {
      def user = User.getById(setup.user.name, false)
      if (user?.getProperty(HudsonPrivateSecurityRealm.Details) == null) {
        user = realm.createAccount(setup.user.name, setup.user.password)
        lines << 'password set for the new user'
      } else if (isNew || setup.user.replace) {
        user.addProperty(HudsonPrivateSecurityRealm.Details.fromPlainPassword(setup.user.password))
        lines << 'password set for the user who was already there'
      } else {
        lines << 'result|This user was already there and keeps the earlier password|' + setup.user.name
      }
      try {
        def mail = jenkins.pluginManager.uberClassLoader.loadClass('hudson.tasks.Mailer$UserProperty')
        user.addProperty(mail.getConstructor(String).newInstance(setup.user.email))
      } catch (ClassNotFoundException e) {
        lines << 'The email address was not saved, as Jenkins has no mail plugin'
      }
      user.save()
      if (isNew) {
        def strategy = new FullControlOnceLoggedInAuthorizationStrategy()
        strategy.allowAnonymousRead = false
        jenkins.authorizationStrategy = strategy
        // The temporary user of the first start.
        if (setup.user.name != 'admin') User.getById('admin', false)?.delete()
        new File(jenkins.rootDir, 'secrets/initialAdminPassword').delete()
        jenkins.installState = InstallState.INITIAL_SETUP_COMPLETED
      }
      lines << 'result|Sign in to Jenkins as|' + setup.user.name
      if (!jenkins.ACL.hasPermission2(user.impersonate2(), Jenkins.ADMINISTER)) {
        lines << 'result|Not an administrator yet. An administrator of this Jenkins must allow it for|' + setup.user.name
      }
    } else {
      lines << 'result|The user was not added, as this Jenkins gets its users from elsewhere|' + realm.descriptor.displayName
    }
  }

  def location = JenkinsLocationConfiguration.get()
  if (setup.user || !location.url) {
    location.url = setup.url
    location.save()
  }

  def provider = SystemCredentialsProvider.instance
  for (login in setup.logins) {
    def credential = new UsernamePasswordCredentialsImpl(CredentialsScope.GLOBAL, login.id,
        login.label + ', added by Aqvion AI', login.username, login.secret)
    def all = provider.getCredentials()
    def old = all.findAll { it.hasProperty('id') && it.id == login.id }
    // This kind of list can only remove a whole collection.
    all.removeAll((Collection) old)
    all.add(credential)
  }
  provider.save()
  if (setup.logins) lines << 'result|Credentials for your jobs|' + setup.logins.collect { it.id }.join(', ')

  if (setup.variables) {
    def property = jenkins.globalNodeProperties.get(EnvironmentVariablesNodeProperty)
    if (property == null) {
      property = new EnvironmentVariablesNodeProperty()
      jenkins.globalNodeProperties.add(property)
    }
    property.envVars.putAll(setup.variables)
    lines << 'result|Variables for your jobs|' + setup.variables.keySet().join(', ')
  }

  if (setup.job) {
    if (jenkins.getItem(setup.job.name) != null) {
      lines << 'result|This job was already there and stays as it is|' + setup.job.name
    } else {
      def quote = { "'" + it.replace('\\', '\\\\').replace("'", "\\'") + "'" }
      def job = jenkins.createProject(WorkflowJob, setup.job.name)
      job.description = 'Fetches the code and lists its files. Added by Aqvion AI as a first job.'
      job.definition = new CpsFlowDefinition("""pipeline {
    agent any
    stages {
        stage('Get the code') {
            steps {
                git url: ${quote(setup.job.address)}, branch: ${quote(setup.job.branch)}, credentialsId: ${quote(setup.job.login)}
            }
        }
        stage('Show the files') {
            steps {
                sh 'ls -la'
            }
        }
    }
}
""", true)
      job.save()
      lines << 'result|First job, start it with Build Now|' + setup.job.name
    }
  }
  jenkins.save()
} catch (Throwable e) {
  lines = ['problem|Jenkins could not be set up: ' + (e.message ?: e.toString()).readLines().first()]
}
''' + _report;

const _setPassword = r'''
import hudson.model.User
import hudson.security.HudsonPrivateSecurityRealm
import jenkins.model.Jenkins
import jenkins.security.seed.UserSeedProperty

def lines = []
try {
  def jenkins = Jenkins.get()
  def file = new File(jenkins.rootDir, 'aqvion-setup.json')
  def login
  try {
    login = new groovy.json.JsonSlurperClassic().parseText(file.getText('UTF-8'))
  } finally {
    file.delete()
  }
  def realm = jenkins.securityRealm
  def user = User.getById(login.name, false)
  if (!jenkins.installState.isSetupComplete()) {
    lines << 'problem|This Jenkins is not set up yet. Use Configure Jenkins first.'
  } else if (!(realm instanceof HudsonPrivateSecurityRealm)) {
    lines << 'problem|This Jenkins gets its users from elsewhere, so change the password there: ' + realm.descriptor.displayName
  } else if (user?.getProperty(HudsonPrivateSecurityRealm.Details) == null) {
    lines << 'problem|This Jenkins has no user ' + login.name + '. Use Configure Jenkins to add it.'
  } else {
    user.addProperty(HudsonPrivateSecurityRealm.Details.fromPlainPassword(login.password))
    // Signs out everyone who used the earlier password.
    user.getProperty(UserSeedProperty)?.renewSeed()
    user.save()
    lines << 'password set for the user who was already there'
    lines << 'result|The new password is for|' + login.name
  }
} catch (Throwable e) {
  lines = ['problem|The password could not be changed: ' + (e.message ?: e.toString()).readLines().first()]
}
''' + _report;
