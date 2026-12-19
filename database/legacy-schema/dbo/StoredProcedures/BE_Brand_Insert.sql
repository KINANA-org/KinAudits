






CREATE PROCEDURE [dbo].[BE_Brand_Insert]
(
	@brandName nvarchar(255),
	@brandNameEN varchar(255),
	@manufacturerId bigint,
	@isActive bit,
	@remarks nvarchar(255),
	@segmentId bigint,
	@brandIdOutput bigint OUTPUT
)
AS
	SET NOCOUNT OFF;
if   
	( SELECT COUNT(b.brandId) from brands as b
	WHERE b.brandName= @brandName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(b.brandId) from brands as b 
	WHERE  b.brandNameEN= @brandNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

Declare @questionID bigint
	INSERT INTO [brands] ([brandName], [brandNameEN], [manufacturerId], [isActive], [remarks], [segmentId]) VALUES (@brandName, @brandNameEN, @manufacturerId, @isActive, @remarks,@segmentId);
	select @brandIdOutput = SCOPE_IDENTITY()

DECLARE brand_cursor CURSOR FOR 
SELECT questionId
FROM surveysQuestions
WHERE surveyId = 3

OPEN brand_cursor

FETCH NEXT FROM brand_cursor 
INTO @questionID

WHILE @@FETCH_STATUS = 0
 BEGIN

        INSERT INTO [brandsQuestions] ([brandId], [questionId]) VALUES (@brandIdOutput, @questionID)
        FETCH NEXT FROM brand_cursor INTO @questionID
  END

CLOSE brand_cursor
DEALLOCATE brand_cursor


SELECT @brandIdOutput =  brandId  FROM brands WHERE brandName = @brandName and manufacturerId = @manufacturerId and isActive = 1

GO

