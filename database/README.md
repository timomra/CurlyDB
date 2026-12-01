# How to load the database

> Prerequisites: MySQL installation

1. In a bash terminal, navigate to the `database/` directory

`$ cd database/`

2. As the dump file was created without `CREATE DATABASE` and `USE` statements, you must first create the database.

`$ mysqladmin -u <username> -p create curlydb`

3. Finally load the dump file into the database with this command.

``$ mysql -u <username> -p curlydb < dump-curlydb-202611282215.sql``

4. You can check that it was successful by running the following commands from within MySQL (after running ``$ mysql -u <username> -p``).

`SHOW DATABASES;`

`USE curlydb;`

`show tables;`

Which should list all tables found in the schema.

---

![CurlyDB database schema](images/Schema_workbench_img_D2.png)
