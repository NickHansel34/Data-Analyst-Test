# Banking Analytics Technical Test

## Description
This project performs banking data analysis using three datasets: `users`, `cards`, and `transactions`.  
All steps, from database creation, CSV import, basic queries, advanced analysis, to creating views, are included in a **single workflow** for convenience and consistency.

## Workflow

### 1. Create Database
- Local MySQL database named `mandiri`.

### 2. Import CSV Data
- Three CSV files: `users_data.csv`, `cards_data.csv`, `transactions.csv`.  
- Use **MySQL Workbench → Table Data Import Wizard**.  
- Ensure **Windows CSV format (CRLF)** and proper column data types.

### 3. Basic Queries
- Analyze total transactions per day/month.  
- Calculate average transaction amount per user.  
- Segment users by gender.  
- **SQL file:** `/sql/10_basic_queries.sql`

### 4. Advanced Analysis
- Insights on new vs returning users.  
- User segmentation based on income and debt.  
- Card analysis (limit, brand, type).  
- **SQL file:** `/sql/20_advanced.sql`

### 5. View `v_transactions_enriched`
- Combines `transactions`, `users`, and `cards`.  
- Ready for Looker Studio dashboards or further analysis.