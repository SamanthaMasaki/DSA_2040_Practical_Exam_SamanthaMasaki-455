-- Enable foreign keys (default in SQL Server)
-- No need for PRAGMA in T-SQL


CREATE TABLE TimeDim (
    time_id INT IDENTITY(1,1) PRIMARY KEY,
    [date] DATE NOT NULL UNIQUE,
    [day] INT,
    [month] INT,
    [quarter] INT,
    [year] INT,
    is_weekend BIT
);

CREATE TABLE CustomerDim (
    customer_id INT IDENTITY(1,1) PRIMARY KEY,
    customer_name NVARCHAR(255),
    country NVARCHAR(100),
    segment NVARCHAR(100)
);

CREATE TABLE ProductDim (
    product_id INT IDENTITY(1,1) PRIMARY KEY,
    stock_code NVARCHAR(50),
    description NVARCHAR(255),
    category NVARCHAR(100)
);

CREATE TABLE SalesFact (
    sale_id INT IDENTITY(1,1) PRIMARY KEY,
    time_id INT NOT NULL,
    customer_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT,
    unit_price DECIMAL(18,2),
    total_sales DECIMAL(18,2),
    FOREIGN KEY (time_id) REFERENCES TimeDim(time_id),
    FOREIGN KEY (customer_id) REFERENCES CustomerDim(customer_id),
    FOREIGN KEY (product_id) REFERENCES ProductDim(product_id)
);
