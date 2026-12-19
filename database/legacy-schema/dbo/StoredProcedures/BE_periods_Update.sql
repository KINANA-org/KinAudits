






Create PROCEDURE [dbo].[BE_periods_Update]
@campaignId bigInt,
@periodName nvarchar(255),
@periodNameEn varchar(255),
@fromdate date,
@toDate date,
@ispublished bit,
@publishNotes nvarchar(255),
@isActive bit,
@remarks nvarchar(255),
@periodId bigInt
AS
	SET NOCOUNT ON;


	if (SELECT COUNT(P.periodId) from periods as P 
	WHERE P.campaignId = @campaignId
	and(( @fromdate Between P.fromDate and P.toDate  
	OR  @toDate Between P.fromDate and P.toDate) and P.periodId != @periodId
	))
	 > 0
	 THROW 70000,'THROW Periods OverlapError ',1
	 ELSE
Update  periods 
SET
   [periodName] =@periodName
      ,[periodNameEN]=@periodNameEn
      ,[campaignId]=@campaignId
      ,[fromDate]=@fromdate
      ,[toDate]=@toDate
      ,[isPublished]=@ispublished
      ,[publishNotes]=@publishNotes
      ,[isActive]=@isActive
      ,[remarks]=@remarks
	  WHERE periodId= @periodId

GO

