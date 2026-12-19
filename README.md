# Практическая работа 13

Деружинский Дмитрий Игоревич, ПМИ

## Платформа

Ubuntu 24.04, QEMU/KVM. Packer создаёт образ QCOW2 на основе официального Ubuntu Cloud Image. Ansible при сборке устанавливает Flask, Gunicorn и Nginx и подготавливает systemd. Второй Playbook создаёт виртуальную машину с диском на основе собранного образа и запускает службы.

## Сборка

На хосте должны быть установлены Packer, Ansible, QEMU и `cloud-image-utils`, `xorriso`. Пользователю нужен доступ к `/dev/kvm`. Все команды выполняются из корня репозитория.

```bash
mkdir -p .runtime
chmod 700 .runtime
ssh-keygen -t ed25519 -N '' -f .runtime/build-key
packer init .
packer validate .
packer build .
```

Шаблон `image.pkr.hcl` использует `prepare-image.yml` и роль `web_image`. Укажите `-var base_image=... -var base_checksum=sha256:...` при сборке из заранее скачанного файла Ubuntu. Packer автоматически создаёт ISO с cloud-init для доступа по SSH и очищает данные временной ВМ перед завершением сборки.

Готовый образ — `output/pr13-pmi-deruzh.qcow2` (QCOW2, 8 GiB виртуального размера). Этот файл создаётся Packer локально. SHA256 полученного образа: `3e9492ed41bc89c2a73460799594513257003f7c9efa7e0852c65f5277487302`. Переменная `image_file` находится в `group_vars/all.yml`.

## Развёртывание

```bash
ansible-playbook -i inventory/hosts.yml deploy.yml
```

Playbook создаёт локальный диск QCOW2, ссылающийся на готовый образ, и seed-образ cloud-init с ключом для новой ВМ. При повторном запуске используются тот же диск и тот же запущенный процесс QEMU. Пакеты приложения уже присутствуют в образе. Службы `status-web` и `nginx` включаются и запускаются.

Nginx слушает порт 80 внутри ВМ и проксирует запросы к Gunicorn на `127.0.0.1:8000`. QEMU перенаправляет порты хоста 2222 (SSH) и 8080 (HTTP).

```bash
curl -i http://127.0.0.1:8080/
curl http://127.0.0.1:8080/health
```

## Проверка перезагрузки и повторного запуска

```bash
ansible-playbook -i inventory/hosts.yml deploy.yml -e verify_reboot=true
ansible-playbook -i inventory/hosts.yml deploy.yml
qemu-img info --force-share --backing-chain .runtime/vm.qcow2
curl -i http://127.0.0.1:8080/
```

Во время проверки Playbook сравнивает boot ID до и после перезагрузки, проверяет состояние и автозапуск служб и доступность Flask через Nginx. Повторный запуск показывает PID той же ВМ и не создаёт новый диск. Исходный образ используется в качестве backing file.

Для завершения работы ВМ после проверок выключите её по SSH:

```bash
ssh -i .runtime/runtime-key -p 2222 -o UserKnownHostsFile=.runtime/known_hosts ubuntu@127.0.0.1 sudo poweroff
```

Для последующего запуска используйте `deploy.yml` с прежним диском. Файлы ключей, образы дисков и временные данные находятся в исключённых из Git каталогах `.runtime` и `output`.

## Материалы проверки

Отчёт PDF и фактический вывод команд находятся в репозитории. Документация: [Packer QEMU](https://developer.hashicorp.com/packer/integrations/hashicorp/qemu/latest/components/builder/qemu), [Ansible provisioner](https://developer.hashicorp.com/packer/integrations/hashicorp/ansible/latest/components/provisioner/ansible).
