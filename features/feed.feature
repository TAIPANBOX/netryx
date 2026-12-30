# netryx installs from its own signed apk feed, so a router adds the key once and apk then checks
# every package. Each arrow names the test that proves the scenario.

Feature: the signed feed

  Scenario: the published key is one apk can verify with
    Given the public key in keys/netryx.pem
    Then it is one EC public key on P-256 and nothing else
    # -> TestFeedPublicKey

  Scenario: the private key cannot reach the repository
    Given every file git would commit
    Then none of them holds a private key
    # -> TestNoPrivateKeyCommittable

  Scenario: nothing reads the signing key without the owner's approval
    When the key pair is made
    Then the keychain item trusts no program, so every read asks the person at the Mac
    And the key is never a program argument
    # -> TestFeedKeyIsReadOnlyWithApproval

  Scenario: the feed is signed on the machine that holds the key
    When the feed is signed
    Then the key reaches a container with no network, on its standard input only
    And when Docker does not answer, signing stops and says so
    # -> TestFeedSigningStaysOnTheMac
