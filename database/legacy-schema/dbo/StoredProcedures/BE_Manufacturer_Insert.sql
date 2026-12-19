






CREATE PROCEDURE [dbo].[BE_Manufacturer_Insert]
(
	@manufacturerName nvarchar(255),
	@manufacturerNameEN varchar(255),
	@logoPath nvarchar(255),
	@isProvideCoolers bit,
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(m.manufacturerId) from manufacturers as m
	WHERE m.manufacturerName = @manufacturerName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(m.manufacturerId) from manufacturers as m
	WHERE m.manufacturerNameEN = @manufacturerNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else


	Declare @manufacturerID bigint
	Declare @questionID bigint

BEGIN TRY



INSERT INTO [manufacturers] ([manufacturerName], [manufacturerNameEN], [logoImgPath], [isProvideCoolers], [isActive], [remarks]) VALUES (@manufacturerName, @manufacturerNameEN, @logoPath, @isProvideCoolers, @isActive, @remarks);

Set @manufacturerID = SCOPE_IDENTITY()	

DECLARE manufacturer_cursor CURSOR FOR 
SELECT questionId
FROM surveysQuestions
WHERE surveyId = 1

OPEN manufacturer_cursor

FETCH NEXT FROM manufacturer_cursor 
INTO @questionID

WHILE @@FETCH_STATUS = 0
 BEGIN

        INSERT INTO [manufacturersQuestions] ([manufacturerId], [questionId]) VALUES (@manufacturerID, @questionID)
        FETCH NEXT FROM manufacturer_cursor INTO @questionID
  END

CLOSE manufacturer_cursor
DEALLOCATE manufacturer_cursor

IF @isProvideCoolers = 1
BEGIN
DECLARE manufacturer_cursor CURSOR FOR 
SELECT questionId
FROM surveysQuestions
WHERE surveyId = 2

OPEN manufacturer_cursor

FETCH NEXT FROM manufacturer_cursor 
INTO @questionID

WHILE @@FETCH_STATUS = 0
 BEGIN

        INSERT INTO [manufacturersQuestions] ([manufacturerId], [questionId]) VALUES (@manufacturerID, @questionID)
        FETCH NEXT FROM manufacturer_cursor INTO @questionID
  END

CLOSE manufacturer_cursor
DEALLOCATE manufacturer_cursor
END

END TRY
BEGIN CATCH

END CATCH

GO

