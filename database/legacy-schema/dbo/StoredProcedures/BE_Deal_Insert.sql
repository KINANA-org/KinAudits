






CREATE PROCEDURE [dbo].[BE_Deal_Insert]
(
	@dealName nvarchar(50),
	@dealNameEN varchar(50),
	@customerId BigInt,
	@accessVisitLog bit,
	@monitorProgress bit,
	@autoReporting bit,
	@isPublished bit,
	@publishNotes nvarchar(max),
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

		-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(D.dealId) from deals as D
	WHERE D.dealName = @dealName
	and D.customerId = @customerId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	(  SELECT COUNT(D.dealId) from deals as D
	WHERE  D.dealNameEN = @dealNameEN
	and D.customerId = @customerId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

INSERT INTO [deals] ([dealName], [dealNameEN],[customerId],[accessVisitLog],[autoReporting],[monitorProgress],[isPublished],[publishNotes], [isActive],[remarks])
 VALUES (@dealName, @dealNameEN, @customerId,@accessVisitLog,@autoReporting,@monitorProgress,@isPublished,@publishNotes, @isActive,@remarks);
	
SELECT [dealName], [dealNameEN],[customerId],[accessVisitLog],[monitorProgress],[isPublished],[publishNotes], [isActive],ISNULL([remarks],'')'remarks' FROM deals WHERE (dealId = SCOPE_IDENTITY())

GO

