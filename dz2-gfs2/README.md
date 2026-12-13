# OTUS - High Load

Terraform скрипт и Ansible плейбук для автоматизации развертывания и настройки общего хранилища c GFS.

Находятся в папках 020-provisioning-yc и 030-configuration.

# Развертывание инфраструктуры

## Установить terraform (для Fedora OS) 

`sudo dnf install -y dnf-plugins-core`

`sudo dnf config-manager addrepo --from-repofile=https://rpm.releases.hashicorp.com/fedora/hashicorp.repo`

`sudo dnf -y install terraform`

## Установить YC cli

`curl -sSL https://storage.yandexcloud.net/yandexcloud-yc/install.sh | bash`

## Зарегистрироваться в YC

`yc init --username=<электронная_почта>`

А дальше по подсказам скрипта.

## Клонировать ранее созданный репозиторий

`git clone https://github.com/Mamykin/otus.git`

## Подгрузить файл authorized_key.json:

`yc iam key create --service-account-name <service_account_name> --output ./020-provisioning-yc/authorized_key.json`

## Файл main.yaml содержит:

- информацию о провайдере;
- блок `data` для получения актуальной версии ОС;
- блоки `variable` со списками ingress портов, которые должны быть доступны у ВМ;
- блоки `resource` для последовательного создания сети, подсети, группы безопасности, дополнительного диска для target-0 и самих ВМ;
- блоки `output` для вывода информации о статическом IP-адресе;
- блок `resource` который по шаблону `inventory.yml.tpl` создает `inventory.yml` для дальнейшего использования при настройке ВМ.

## Файл cloud-init.yaml содержит:

- информацию о создаваемом пользователе, его пароль в хэшированном виде и SSH-ключ.
- информацию о прокси сервере (пришлось добавить ссылку на свой из-за невозможности обращения с российских IP адресов к репозиторию "Fedora 43 openh264 (From Cisco) - x86_64")

## Перед запуском создания окружения необходимо:

- в файле cloud-init.yaml указать свой публичный ключ;
- в файле cloud-init.yaml указать свой хэшированный пароль (mkpasswd -m sha-512 <пароль)>;
- в файле cloud-init.yaml при необходимости удалить write_files, но рекомендовалось бы для проверки оставить;
- в файле main.tf в provider указать свой folder_id.

## Для создания окружения и ВМ необходимо выполнить следующие команды

`terraform init`

`terraform apply --auto-aaprove`

# Настройка кластера Pacemaker/Corosync и target ноды

## Установка Ansible (на Fedora OS)

`sudo dnf install ansible -y`

## Плейбук main.yaml содержит:

- задачу для удаления некорректных записей о localhost из /etc/hosts; 
- задачу для внесения корректных DNS-записей в /etc/hosts на всех нодах;
- роль по созданию PCS кластера;
- задачи по сбору IQN'ов с initiator-нод в и сохранение их в файл `./roles/target/vars/iqns.yml` для роли настройки target-ноды;
- роль по настройке iSCSI таргета;
- роль по discovery и логину на таргет, настройке DLM.

Все задачи написаны индепотентными, то есть необходимость выполнения определяется результаьами выполнения предварительных задач (например на наличие соответствующих файлов или результатов выполнения команд).

## Запуск плебука

`ansible-playbook -i inventory.yml ./030-configuration/main.yml`

## Проверки 

Форматирование:

`ansible initiators -i inventory.yml -m command -a "sudo mkfs.gfs2 -O -p lock_dlm -t otuscluster:gfs2 -j 3 /dev/sda"`

Монтирование:

`ansible initiators -i inventory.yml -m command -a "sudo mount /dev/sda /mnt"`

Проверка:

`ansible initiators -i inventory.yml -m command -a "sudo ls -la /mnt"`

`ssh user@<initiator_hostname> "sudo touch /mnt/test"`













