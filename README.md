# DSA_2040_Practical_Exam_SamanthaMasaki-455
# This is my End-Semester Practical Exam.
# Data Warehouse Design.
## Task 1: Data Warehouse 
***Designing a star schema.***
![alt text](<DSA_2040_Practical_Exam_SamanthaMasaki-455/star schema.drawio.png>)


***Reason for choosing star schema over snowflake.***
- I chose a star schema because it is simpler, faster to query, and optimized for OLAP operations. The denormalized dimension tables avoid excessive joins and speed up aggregations. Snowflake schema normalizes dimensions into multiple related tables, which can save space but increases query complexity and slows down performance for analytical workloads.


***SQL Create Table Statement***
- File name : `queries.sql`
- ***retail.db*** is the database that contains the one fact table and the three dimensional tables in the ***queries.sql***


### Task 2: ETL Process Implementation.
***Extracting***
Load the Dataset that was extracted online;
```
# Read the Online Retail Excel file into a pandas DataFrame
file_path = r'C:\Users\ADMIN\Downloads\END-SEMESTER DSA-2040A (Masaki)\DSA_2040_Practical_Exam_SamanthaMasaki-455\Data Warehousing\Online Retail.xlsx'
df = pd.read_excel(file_path)

# Handle missing values by dropping rows with any missing data
df_clean = df.dropna()

# Convert 'InvoiceDate' column to datetime format
df_clean['InvoiceDate'] = pd.to_datetime(df_clean['InvoiceDate'])

# Display the first few rows to verify
df_clean.head()
```

The outcome was as shown;
![alt text](image.png)

***Transforming***
- Clean, reformat, and enrich the extracted data so it’s ready for analysis.
```
# Calculate TotalSales column
df_clean['TotalSales'] = df_clean['Quantity'] * df_clean['UnitPrice']

print('Rows after dropna:', len(df_clean))

# Remove outliers: Quantity < 0 or UnitPrice <= 0
df_clean = df_clean[(df_clean['Quantity'] >= 0) & (df_clean['UnitPrice'] > 0)]
print('Rows after removing outliers:', len(df_clean))

# Check min and max InvoiceDate
print('InvoiceDate range:', df_clean['InvoiceDate'].min(), 'to', df_clean['InvoiceDate'].max())

# Try to filter data for sales in the last year (from 2024-08-12 to 2025-08-12)
current_date = pd.Timestamp('2025-08-12')
one_year_ago = current_date - pd.Timedelta(days=365)
df_last_year = df_clean[(df_clean['InvoiceDate'] >= one_year_ago) & (df_clean['InvoiceDate'] <= current_date)]
print('Rows after date filter:', len(df_last_year))

# If no rows, use the most recent year in the data
if df_last_year.empty:
    print('No rows in the last year, using most recent year in data instead.')
    max_date = df_clean['InvoiceDate'].max()
    min_date = max_date - pd.Timedelta(days=365)
    df_last_year = df_clean[(df_clean['InvoiceDate'] >= min_date) & (df_clean['InvoiceDate'] <= max_date)]
    print('Rows in most recent year:', len(df_last_year))

# Create customer summary: total purchases and country
customer_summary = df_last_year.groupby('CustomerID').agg(
    TotalPurchases=('TotalSales', 'sum'),
    Country=('Country', 'first')
).reset_index()

# Display the first few rows of the customer summary
customer_summary.head()
```

- Adds a TotalSales column, Removes Invalid transactions with 0, Shows the earliest and latest invoice date in the cleaned data,Filters the last months then Groups the last year’s transactions by customer ID.
The outcome was as shown;
![alt text](image-1.png)


***Loading***
- Keeping the transformed data into a target system so it can be analyzed.
```
# Create/connect to SQLite database
conn = sqlite3.connect('retail_dw.db')

# Prepare fact and dimension tables
sales_fact = df_last_year[['InvoiceNo', 'StockCode', 'Description', 'Quantity', 'InvoiceDate', 'UnitPrice', 'CustomerID', 'Country', 'TotalSales']].copy()
customer_dim = customer_summary.copy()
time_dim = df_last_year[['InvoiceDate']].drop_duplicates().copy()
time_dim['Year'] = time_dim['InvoiceDate'].dt.year
time_dim['Month'] = time_dim['InvoiceDate'].dt.month
time_dim['Day'] = time_dim['InvoiceDate'].dt.day

# Load tables into SQLite
sales_fact.to_sql('SalesFact', conn, if_exists='replace', index=False)
customer_dim.to_sql('CustomerDim', conn, if_exists='replace', index=False)
time_dim.to_sql('TimeDim', conn, if_exists='replace', index=False)

# Close connection
conn.close()

print('Data loaded into retail_dw.db: SalesFact, CustomerDim, TimeDim tables.')
```



***Full ETL Process***
- To show how the full ETL processes works from extracting to transforming ro loading.
```
def full_etl_process(excel_path, db_path):
    import pandas as pd
    import sqlite3
    import os

    print('Starting ETL process...')

    # Extraction
    df = pd.read_excel(excel_path)
    print(f'Rows after extraction: {len(df)}')

    # Drop missing values
    df_clean = df.dropna()
    print(f'Rows after dropna: {len(df_clean)}')

    # Convert InvoiceDate to datetime
    df_clean['InvoiceDate'] = pd.to_datetime(df_clean['InvoiceDate'])

    # Transformation
    df_clean['TotalSales'] = df_clean['Quantity'] * df_clean['UnitPrice']
    df_clean = df_clean[(df_clean['Quantity'] >= 0) & (df_clean['UnitPrice'] > 0)]
    print(f'Rows after removing outliers: {len(df_clean)}')
```


### Task 3: OLAP Queries Analysis.
***Roll-up:***
 - The goal is to summarize sales data at a higher level by aggregating total sales by country and quarter to identify overall performance trends across regions and time periods.


```
SELECT c.Country,
	   strftime('%Y', s.InvoiceDate) AS Year,
	   ((strftime('%m', s.InvoiceDate)-1)/3 + 1) AS Quarter,
	   SUM(s.TotalSales) AS TotalSales
FROM SalesFact s
JOIN CustomerDim c ON s.CustomerID = c.CustomerID
GROUP BY c.Country, Year, Quarter
ORDER BY c.Country, Year, Quarter;
```


***Drill-down:***
The goal is to break down aggregated data to a more detailed level, showing individual sales transactions for a specific country (Netherlands) organized by month for deeper analysis.

```
SELECT s.InvoiceNo, s.InvoiceDate, s.TotalSales, strftime('%Y-%m', s.InvoiceDate) AS YearMonth
FROM SalesFact s
JOIN CustomerDim c ON s.CustomerID = c.CustomerID
WHERE c.Country = 'Netherlands'
ORDER BY YearMonth, s.InvoiceNo;
```

***Slice:***
The goal is to focus on a specific subset of data by isolating and summing total sales for products in the electronics category to assess category-specific performance.
```
SELECT SUM(TotalSales) AS ElectronicsSales
FROM SalesFact
WHERE StockCode LIKE '%ELECTRONICS%';
```


***Bar Chart Visualization***
```
import sqlite3
import pandas as pd
import matplotlib.pyplot as plt

# Connect to the database
conn = sqlite3.connect(r'C:\Users\ADMIN\Downloads\END-SEMESTER DSA-2040A (Masaki)\DSA_2040_Practical_Exam_SamanthaMasaki-455\Data Warehousing\retail_dw.db')

# Drill-down: Sales details for a specific country by month (example: Netherlands)
drilldown_query = '''
SELECT s.InvoiceNo, s.InvoiceDate, s.TotalSales, strftime('%Y-%m', s.InvoiceDate) AS YearMonth
FROM SalesFact s
JOIN CustomerDim c ON s.CustomerID = c.CustomerID
WHERE c.Country = 'Netherlands'
ORDER BY YearMonth, s.InvoiceNo;
'''
drilldown_df = pd.read_sql_query(drilldown_query, conn)
conn.close()

# Pivot for visualization
pivot_df = drilldown_df.pivot_table(index=['YearMonth'], values='TotalSales', aggfunc='sum')
pivot_df.plot(kind='bar', figsize=(10,6))
plt.title('Sales by Month')
plt.ylabel('Total Sales')
plt.xlabel('Month')
plt.tight_layout()
plt.savefig(r'C:\Users\ADMIN\Downloads\END-SEMESTER DSA-2040A (Masaki)\DSA_2040_Practical_Exam_SamanthaMasaki-455\Data Warehousing\drilldown_sales_Netherlands_by_month.png')
plt.show()
```

- The output is;
![alt text](<Data Warehousing/drilldown_sales_Netherlands_by_month.png>)

***Analyzing the results.
- Highest Sales Peaks are August 2011 and October 2011 are both above 40,000, indicating strong performance. Countries with higher sales are clearly distinguishable, and the chart reveals which quarters had peaks or dips for each region.
- The data helps identify overall seasonal trends across different places.
- Roll-up, Drill-down and Slice.
- The performance of particular product segments is highlighted by the slice inquiry, which focuses on the electronics category's total sales.If sales of electronics are good, the company might decide to invest in relevant marketing, improve supplier terms, or broaden its product line. On the other hand, poor sales in a category can lead to a reassessment of price, customer interaction tactics, or product quality.
- The data warehouse structure—fact and dimension tables—enables flexible, multi-dimensional analysis. Decision-makers can quickly generate reports, visualize trends, and answer ad-hoc business questions. This supports both strategic planning and day-to-day operations, driving data-driven decisions that improve profitability, customer satisfaction, and competitive advantage.

# DATA MINING.
### Task 1: Data Preprocessing and Exploration.
### Loading the Iris Dataset.
- Loading the Iris data and Handling any missing values.
```
# Load the Iris dataset
iris = load_iris()

# Convert to pandas DataFrame
iris_df = pd.DataFrame(data=iris.data, columns=iris.feature_names)
iris_df['target'] = iris.target

# Display the first few rows
iris_df.head()
```

- The output is;
![alt text](image-4.png)
- results show that they are no missing values.


### Processing Iris Dataset.
- Normalize features using Min-Max scaling and One-hot encode the class label

```
# Summary statistics
print('Summary statistics:')
print(iris_df.describe())
```

- The output is; 
![alt text](image-5.png)

### Visualization.
***Pair Plot***
```
# Pairplot visualization
sns.pairplot(iris_df, hue='target', palette='Set2')
plt.suptitle('Iris Dataset Pairplot', y=1.02)
plt.show()
```

- Output; 
![alt text](image-6.png)
- It shows that there is Clear separation between species clusters and petal measurements show strongest differentiation.

***Correlation Heatmap***
```
# Correlation heatmap
plt.figure(figsize=(8,6))
sns.heatmap(iris_df.drop('target', axis=1).corr(), annot=True, cmap='coolwarm')
plt.title('Feature Correlation Heatmap')
plt.show()
```

- Output;
![alt text](image-7.png)
- Weak correlation: sepal width vs other features. Moderate correlation: sepal length vs petal features. Strong correlation: petal length vs petal width.

***Boxplots for outlier detection***
```
# Boxplots for outlier detection
plt.figure(figsize=(12,8))
iris_df.drop('target', axis=1).boxplot()
plt.title('Boxplots for Outlier Detection')
plt.ylabel('Value')
plt.xticks(rotation=45)
plt.show()
```

- Output;
![alt text](image-9.png)
- Sepal width is the only feature here with clear statistical outliers.
Petal length shows the largest variability, while sepal width shows the least.
Outlier detection like this helps decide if you should remove, adjust, or keep these points for analysis.


***Split data into train/test.***

```
def split_train_test(df, test_size=0.2, random_state=42):
    """
    Splits the input DataFrame into train and test sets.
    Returns: train_df, test_df
    """
    train_df, test_df = train_test_split(df, test_size=test_size, random_state=random_state)
    print(f'Train shape: {train_df.shape}, Test shape: {test_df.shape}')
    return train_df, test_df

# Example usage:
train_df, test_df = split_train_test(iris_preprocessed)
```

- Output;
![alt text](image-10.png)

### Task 2: Clustering analysis.
***Applying K-Means clustering***
***Find Optimal K***
- Output;
![alt text](image-16.png)

***K-Means clustering with k=3***
- Output; 
![alt text](image-17.png)

***Analyzation***
-The K-Means model with k=3 achieved an Adjusted Rand Index, indicating a reasonably strong alignment with the actual species classes. The clustering successfully separated Setosa due to its distinct petal dimensions, while overlap occurred between Versicolor and Virginica, causing some misclassifications. With k=2, ARI dropped, as the model merged species into broader groups, losing granularity. With k=4.
- ARI also declined, as the model over-segmented, creating artificial splits within species. The elbow curve confirmed that k=3 was optimal, balancing accuracy and simplicity.
- The scatter plot revealed three fairly compact clusters, although boundaries were not perfectly sharp for similar species.



### Task 3: Classification and Association Rule Mining 
### A. Classification.
***Evaluation Metrics***
![alt text](image-11.png)
- 96.7% Accuracy: Almost all the 30 test samples were classified correctly
- precision=97% : Hardly any false positives for any class
- recall=96.7% : Hardly any false negatives for any class
- f1-score=96.7% : almost a perfect balance between precision and recall.

***Decision Tree Visualization***
![alt text](image-12.png)
- petal length ≤ 4.95 cm and petal width ≤ 4.85 cm separate versicolor
petal width ≤ 4.85 cm finalizes virginica isolation


***KNN Comparison.***
```
# 2. Compare with KNN (k=5)
knn = KNeighborsClassifier(n_neighbors=5)
knn.fit(X_train, y_train)
y_pred_knn = knn.predict(X_test)

# Metrics for KNN
print("\n--- KNN (k=5) Performance ---")
print(f"Accuracy: {accuracy_score(y_test, y_pred_knn):.3f}")
print(f"Precision (macro avg): {precision_score(y_test, y_pred_knn, average='macro'):.3f}")
print(f"Recall (macro avg): {recall_score(y_test, y_pred_knn, average='macro'):.3f}")
print(f"F1-score (macro avg): {f1_score(y_test, y_pred_knn, average='macro'):.3f}")
```

- Output; 
![alt text](image-13.png)

It is clear that the best model is KNN with 100% accuracy


### B. Association.
***Basket Data***
```
# Define item list
item_pool = [
    'cooking_oil', 'wheat_flour', 'rice', 'tomato_paste',
    'plantain_chips', 'oranges', 'bananas', 'apples',
    'palm_oil', 'indomie', 'groundnut', 'pure_water',
    'detergent', 'body_lotion', 'matches', 'mangoes',
    'pineapples', 'watermelon', 'coca_cola', 'fanta'
]

# Generate transaction data
random.seed(42)
transactions = []
for _ in range(50):
    basket = random.sample(item_pool, k=random.randint(3, 8))
    
    # Natural item pairings
    if 'rice' in basket and random.random() > 0.3:
        basket.append('tomato_paste')
    if 'indomie' in basket and random.random() > 0.4:
        basket.append('eggs')
    
    transactions.append(list(set(basket)))
```


***Converting to one-hot encoding***

```
# Convert to one-hot encoding
te = TransactionEncoder()
te_ary = te.fit(transactions).transform(transactions)
df = pd.DataFrame(te_ary, columns=te.columns_)
```

***Mining Association Rules***
```
# Mine association rules
frequent_itemsets = apriori(df, min_support=0.2, use_colnames=True)
rules = association_rules(frequent_itemsets, metric="confidence", min_threshold=0.5)
```

- Output;
![alt text](image-15.png)

