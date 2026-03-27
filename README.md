# 🌯 ShaurmaHub

Мобильное приложение-маркетплейс шаурмичной. Клиент-серверная архитектура с деплоем в Kubernetes.

## Стек технологий

| Компонент | Технология |
|-----------|-----------|
| Мобильный клиент | Flutter (Dart) |
| Backend API | Go + Gin |
| База данных | PostgreSQL 16 |
| Контейнеризация | Docker |
| Оркестрация | Kubernetes (Minikube) |

## Архитектура

```
┌─────────────────┐        HTTP REST        ┌──────────────────┐
│  Flutter App    │ ──────────────────────▶ │   Go + Gin API   │
│  (FlutLab.io)   │ ◀────────────────────── │   :8080          │
└─────────────────┘        JSON             └────────┬─────────┘
                                                     │ SQL
                                            ┌────────▼─────────┐
                                            │   PostgreSQL 16   │
                                            │   :5432           │
                                            └──────────────────┘
```

## REST API

| Метод | Endpoint | Описание |
|-------|----------|----------|
| GET | `/health` | Проверка работоспособности |
| GET | `/items` | Список всех позиций |
| GET | `/items?category=Шаурма` | Фильтр по категории |
| GET | `/items/:id` | Одна позиция |
| POST | `/items` | Создать позицию |
| PUT | `/items/:id` | Обновить позицию |
| DELETE | `/items/:id` | Удалить позицию |

### Пример тела запроса (POST/PUT)
```json
{
  "name": "Классическая шаурма",
  "description": "Курица, овощи, соус",
  "price": 350,
  "category": "Шаурма",
  "emoji": "🌯",
  "available": true
}
```

---

## 🚀 Способ 1: Локальный запуск через Docker Compose

### Требования
- Docker Desktop

### Запуск
```bash
# Клонировать репозиторий
git clone https://github.com/<your-username>/shaurmahub.git
cd shaurmahub

# Запустить backend + PostgreSQL
docker-compose up --build -d

# Проверить что работает
curl http://localhost:8080/health
# {"status":"ok"}

curl http://localhost:8080/items
# [...список шаурмы...]
```

### Остановка
```bash
docker-compose down
```

---

## ☸️ Способ 2: Kubernetes (Minikube)

### Требования
- Docker Desktop
- Minikube

### Установка Minikube (если нет)
```bash
# macOS
brew install minikube

# Windows (через Chocolatey)
choco install minikube

# Или скачать с https://minikube.sigs.k8s.io/docs/start/
```

### Деплой
```bash
# 1. Запустить Minikube
minikube start

# 2. Переключиться на Docker-среду Minikube
eval $(minikube docker-env)          # macOS/Linux
# или для Windows PowerShell:
# minikube docker-env | Invoke-Expression

# 3. Собрать образ backend внутри Minikube
docker build -t shaurmahub-backend:latest ./backend

# 4. Применить Kubernetes-манифесты
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/postgres.yaml
kubectl apply -f k8s/backend.yaml

# 5. Подождать, пока поды запустятся
kubectl get pods --watch
# Дождись STATUS = Running для всех подов

# 6. Получить URL для доступа к API
minikube service shaurmahub-service --url
# Например: http://192.168.49.2:30080

# 7. Проверить
curl http://192.168.49.2:30080/health
```

### Полезные команды kubectl
```bash
kubectl get pods                          # список подов
kubectl get services                      # список сервисов
kubectl logs deployment/shaurmahub-backend # логи backend
kubectl describe pod <pod-name>           # детали пода
kubectl delete -f k8s/                    # удалить всё
```

---

## 📱 Flutter-клиент (FlutLab)

1. Открыть [flutlab.io](https://flutlab.io)
2. Создать новый проект «Flutter Default Project»
3. Заменить `lib/main.dart` на содержимое `frontend/lib/main.dart`
4. В файле `main.dart` найти строку:
   ```dart
   const String kBaseUrl = 'http://localhost:8080';
   ```
5. Заменить адрес на IP своего компьютера:
   - **Docker Compose:** `http://<IP-компьютера>:8080`
   - **Minikube:** `http://<minikube-ip>:30080`
   
   Найти IP компьютера: `ipconfig` (Windows) или `ifconfig` (Mac/Linux)

6. Открыть `pubspec.yaml` в FlutLab и добавить зависимость `http: ^1.2.1`
7. Нажать **Build**

---

## Функциональность приложения

- 🌯 **Каталог** — сетка позиций меню с фильтром по категориям (Шаурма / Напитки / Закуски)
- ➕ **Добавить** — FAB открывает форму создания новой позиции
- ✏️ **Редактировать** — через меню на карточке (три точки)
- 🗑️ **Удалить** — с подтверждением
- 🛒 **Корзина** — добавление товаров, изменение количества, оформление заказа
- 🔄 **Pull-to-refresh** — обновление списка свайпом вниз

## Структура репозитория

```
shaurmahub/
├── frontend/
│   ├── lib/
│   │   └── main.dart        # Flutter-приложение
│   └── pubspec.yaml         # Зависимости Flutter
├── backend/
│   ├── main.go              # Go + Gin API
│   ├── go.mod               # Go-модуль
│   └── Dockerfile           # Образ для backend
├── k8s/
│   ├── configmap.yaml       # Переменные окружения
│   ├── postgres.yaml        # PostgreSQL Deployment + Service + PVC
│   └── backend.yaml         # Backend Deployment + Service (NodePort)
├── docker-compose.yml       # Локальный запуск
└── README.md
```
