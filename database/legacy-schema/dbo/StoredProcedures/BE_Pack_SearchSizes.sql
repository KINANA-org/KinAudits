






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Pack_SearchSizes] 

@packTypeID bigint = -1,
@packUseID bigint = -1,
@packUnitSize bigint


AS
BEGIN
	SET NOCOUNT ON;
SELECT DISTINCT packSize
FROM            packs
						 WHERE
						 (@packTypeID =-1 OR packs.packTypeId= @packTypeID  )	
						 AND (@packUseID =-1 OR packs.packUseId=@packUseID)		
						 AND (@packUnitSize =-1 OR packs.sizeUnitId=@packUnitSize)		
End

GO

