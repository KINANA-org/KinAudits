






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_PackType_SelectByID] 

@packTypeID bigint = -1

AS
BEGIN
	SET NOCOUNT ON;
SELECT * from packTypes
where packTypeId = 		@packTypeID and isActive =1
End

GO

