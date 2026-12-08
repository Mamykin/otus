all:
  vars:
    ansible_user: user
    ansible_ssh_private_key_file: ~/.ssh/major
    ansible_python_interpreter: /usr/bin/python3
  children:
    targets:
      hosts:
        target-0:
          ansible_host: ${target_0}
    initiators:
      hosts:
        initiator-1:
          ansible_host: ${initiator_1}
        initiator-2:
          ansible_host: ${initiator_2}
        initiator-3:
          ansible_host: ${initiator_3}
