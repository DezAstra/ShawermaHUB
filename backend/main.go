package main

import (
	"database/sql"
	"log"
	"net/http"
	"os"
	"strconv"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	_ "github.com/lib/pq"
)

// ============================================================
// МОДЕЛЬ
// ============================================================

type Item struct {
	ID          int     `json:"id"`
	Name        string  `json:"name"`
	Description string  `json:"description"`
	Price       float64 `json:"price"`
	Category    string  `json:"category"`
	Emoji       string  `json:"emoji"`
	Available   bool    `json:"available"`
}

// ============================================================
// БД
// ============================================================

var db *sql.DB

func initDB() {
	dsn := os.Getenv("DATABASE_URL")
	if dsn == "" {
		dsn = "host=localhost port=5432 user=postgres password=postgres dbname=shaurmahub sslmode=disable"
	}

	var err error
	db, err = sql.Open("postgres", dsn)
	if err != nil {
		log.Fatal("cannot open db:", err)
	}
	if err = db.Ping(); err != nil {
		log.Fatal("cannot ping db:", err)
	}

	_, err = db.Exec(`
		CREATE TABLE IF NOT EXISTS items (
			id          SERIAL PRIMARY KEY,
			name        TEXT    NOT NULL,
			description TEXT    NOT NULL DEFAULT '',
			price       NUMERIC NOT NULL DEFAULT 0,
			category    TEXT    NOT NULL DEFAULT 'Шаурма',
			emoji       TEXT    NOT NULL DEFAULT '🌯',
			available   BOOLEAN NOT NULL DEFAULT TRUE
		)
	`)
	if err != nil {
		log.Fatal("cannot create table:", err)
	}

	// Начальные данные
	var count int
	db.QueryRow("SELECT COUNT(*) FROM items").Scan(&count)
	if count == 0 {
		seed := []Item{
			{Name: "Классическая шаурма", Description: "Курица, овощи, соус чесночный, лаваш", Price: 350, Category: "Шаурма", Emoji: "🌯", Available: true},
			{Name: "Шаурма XXL", Description: "Двойная порция мяса, сыр, соус", Price: 490, Category: "Шаурма", Emoji: "🌯", Available: true},
			{Name: "Вегетарианская", Description: "Фалафель, овощи, соус тхини", Price: 310, Category: "Шаурма", Emoji: "🥙", Available: true},
			{Name: "Острая шаурма", Description: "Курица, перец халапеньо, острый соус", Price: 370, Category: "Шаурма", Emoji: "🔥", Available: true},
			{Name: "Кола 0.5", Description: "Холодная кола", Price: 100, Category: "Напитки", Emoji: "🥤", Available: true},
			{Name: "Айран", Description: "Освежающий кисломолочный напиток", Price: 90, Category: "Напитки", Emoji: "🥛", Available: true},
			{Name: "Картошка фри", Description: "Хрустящая, с соусом на выбор", Price: 150, Category: "Закуски", Emoji: "🍟", Available: true},
			{Name: "Луковые кольца", Description: "Жареные в кляре", Price: 130, Category: "Закуски", Emoji: "🧅", Available: false},
		}
		for _, item := range seed {
			db.Exec(
				"INSERT INTO items (name, description, price, category, emoji, available) VALUES ($1,$2,$3,$4,$5,$6)",
				item.Name, item.Description, item.Price, item.Category, item.Emoji, item.Available,
			)
		}
		log.Println("Seed data inserted")
	}
}

// ============================================================
// HANDLERS
// ============================================================

// GET /items
func getItems(c *gin.Context) {
	category := c.Query("category")

	var rows *sql.Rows
	var err error
	if category != "" {
		rows, err = db.Query(
			"SELECT id, name, description, price, category, emoji, available FROM items WHERE category=$1 ORDER BY id",
			category,
		)
	} else {
		rows, err = db.Query(
			"SELECT id, name, description, price, category, emoji, available FROM items ORDER BY id",
		)
	}
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	defer rows.Close()

	items := []Item{}
	for rows.Next() {
		var item Item
		rows.Scan(&item.ID, &item.Name, &item.Description, &item.Price, &item.Category, &item.Emoji, &item.Available)
		items = append(items, item)
	}
	c.JSON(http.StatusOK, items)
}

// GET /items/:id
func getItem(c *gin.Context) {
	id, err := strconv.Atoi(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid id"})
		return
	}
	var item Item
	err = db.QueryRow(
		"SELECT id, name, description, price, category, emoji, available FROM items WHERE id=$1", id,
	).Scan(&item.ID, &item.Name, &item.Description, &item.Price, &item.Category, &item.Emoji, &item.Available)
	if err == sql.ErrNoRows {
		c.JSON(http.StatusNotFound, gin.H{"error": "not found"})
		return
	}
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusOK, item)
}

// POST /items
func createItem(c *gin.Context) {
	var item Item
	if err := c.ShouldBindJSON(&item); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	err := db.QueryRow(
		"INSERT INTO items (name, description, price, category, emoji, available) VALUES ($1,$2,$3,$4,$5,$6) RETURNING id",
		item.Name, item.Description, item.Price, item.Category, item.Emoji, item.Available,
	).Scan(&item.ID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusCreated, item)
}

// PUT /items/:id
func updateItem(c *gin.Context) {
	id, err := strconv.Atoi(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid id"})
		return
	}
	var item Item
	if err := c.ShouldBindJSON(&item); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	item.ID = id
	res, err := db.Exec(
		"UPDATE items SET name=$1, description=$2, price=$3, category=$4, emoji=$5, available=$6 WHERE id=$7",
		item.Name, item.Description, item.Price, item.Category, item.Emoji, item.Available, id,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	n, _ := res.RowsAffected()
	if n == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "not found"})
		return
	}
	c.JSON(http.StatusOK, item)
}

// DELETE /items/:id
func deleteItem(c *gin.Context) {
	id, err := strconv.Atoi(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid id"})
		return
	}
	res, err := db.Exec("DELETE FROM items WHERE id=$1", id)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	n, _ := res.RowsAffected()
	if n == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "not found"})
		return
	}
	c.JSON(http.StatusOK, gin.H{"message": "deleted"})
}

// GET /health
func health(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"status": "ok"})
}

// ============================================================
// MAIN
// ============================================================

func main() {
	initDB()

	r := gin.Default()

	// CORS — разрешаем запросы из любых источников (нужно для Flutter Web/FlutLab)
	r.Use(cors.New(cors.Config{
		AllowAllOrigins: true,
		AllowMethods:    []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowHeaders:    []string{"Origin", "Content-Type", "Authorization"},
	}))

	r.GET("/health", health)
	r.GET("/items", getItems)
	r.GET("/items/:id", getItem)
	r.POST("/items", createItem)
	r.PUT("/items/:id", updateItem)
	r.DELETE("/items/:id", deleteItem)

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Printf("ShaurmaHub API running on :%s", port)
	r.Run(":" + port)
}
